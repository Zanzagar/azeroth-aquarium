// A closed set of NTFS operations. No caller-selected destination,
// replacement flag, or operation that deletes the selected .scr.
// https://learn.microsoft.com/windows-hardware/drivers/ddi/ntifs/ns-ntifs-_file_rename_information
// https://learn.microsoft.com/windows/win32/api/winternl/nf-winternl-ntopenfile
// https://learn.microsoft.com/windows/win32/api/fileapi/nf-fileapi-createfilew
#include <stdlib.h>
#include <string.h>

enum entry { STAGE, SAVER, PREVIOUS, PART, FAILED, NONE };
#define SCR_NAME L"Azeroth Aquarium.scr"
static const wchar_t *const names[NONE]={
  SCR_NAME L".placing",SCR_NAME,L"previous.copy",L"new.copy",L"failed.copy"
};
struct step { const wchar_t *verb; enum entry source, target; enum entry witness; };
static const struct step steps[]={
  {L"ready",NONE,NONE,NONE},
  {L"reserve",SAVER,PREVIOUS,NONE}, {L"publish",PART,SAVER,NONE},
  {L"withdraw",SAVER,FAILED,PREVIOUS}, {L"reinstate",PREVIOUS,SAVER,NONE},
  {L"discard",PREVIOUS,NONE,SAVER}, {L"retire",FAILED,NONE,SAVER},
  {L"clean",PART,NONE,NONE}, {L"finish",STAGE,NONE,NONE}
};
#define PATH_CAP 260
// Only the parent is opened by path. Keep space for the longest name
// the installer will need when it inspects the staged files.
static int folder_path(wchar_t *path,const wchar_t *scr) {
  size_t n=wcslen(scr);
  if(n+sizeof(L".placing\\previous.copy")/sizeof(wchar_t)>PATH_CAP) return FALSE;
  if(n<4 || scr[1]!=L':' || scr[2]!=L'\\' ||
     !((scr[0]>=L'A'&&scr[0]<=L'Z') || (scr[0]>=L'a'&&scr[0]<=L'z')) ||
     wcschr(scr+2,L':') || wcschr(scr,L'/') || wcsstr(scr,L"\\\\") ||
     wcsstr(scr,L".\\") || wcsstr(scr,L" \\")) return FALSE;
  const wchar_t *name=wcsrchr(scr,L'\\')+1;
  if(wcscmp(name,names[SAVER])) return FALSE;
  size_t parent=(size_t)(name-scr);
  if(parent>3) parent--;
  memcpy(path,scr,parent*sizeof(wchar_t));
  path[parent]=0;
  return TRUE;
}

static uint64_t pair64(DWORD high,DWORD low) { return ((uint64_t)high<<32)|low; }
static int same_time(FILETIME time,uint64_t ns) {
  return ns && ns%100==0 &&
    pair64(time.dwHighDateTime,time.dwLowDateTime)==116444736000000000ull+ns/100;
}
// Match libuv's st_ctim. Renames can advance ChangeTime. Only the
// original open handle can supply proof for the next step.
// https://learn.microsoft.com/windows/win32/api/winbase/ns-winbase-file_basic_info
static uint64_t changed_ns(HANDLE h) {
  FILE_BASIC_INFO info={0};
  if(!GetFileInformationByHandleEx(h,FileBasicInfo,&info,sizeof info) ||
     info.ChangeTime.QuadPart<=116444736000000000ll) return 0;
  uint64_t ticks=(uint64_t)info.ChangeTime.QuadPart-116444736000000000ull;
  return ticks<=UINT64_MAX/100 ? ticks*100 : 0;
}

static int verified(HANDLE h,int directory,const uint64_t *stamp) {
  wchar_t fs[32]={0};
  BY_HANDLE_FILE_INFORMATION i={0};
  if(h==INVALID_HANDLE_VALUE || GetFileType(h)!=FILE_TYPE_DISK ||
     !GetVolumeInformationByHandleW(h,NULL,0,NULL,NULL,NULL,fs,32) || wcscmp(fs,L"NTFS") ||
     !GetFileInformationByHandle(h,&i) || (i.dwFileAttributes&FILE_ATTRIBUTE_REPARSE_POINT) ||
     !!(i.dwFileAttributes&FILE_ATTRIBUTE_DIRECTORY)!=directory) return FALSE;
  if(!stamp) return FALSE;
  if(!stamp[0] || !stamp[1] || i.dwVolumeSerialNumber!=stamp[0] ||
     pair64(i.nFileIndexHigh,i.nFileIndexLow)!=stamp[1] || !same_time(i.ftCreationTime,stamp[2])) return FALSE;
  if(directory) return TRUE;
  return (i.nNumberOfLinks==1 || i.nNumberOfLinks==2) && stamp[3] &&
    pair64(i.nFileSizeHigh,i.nFileSizeLow)==stamp[3] && same_time(i.ftLastWriteTime,stamp[4]) &&
    stamp[5] && changed_ns(h)==stamp[5];
}

// An ancestor junction can change during an operation. Every subsequent
// lookup uses a single fixed name under a verified, still-open directory.
struct folders { HANDLE parent,stage; };
static HANDLE root(const struct folders *dirs,enum entry leaf) {
  return leaf==STAGE || leaf==SAVER ? dirs->parent : dirs->stage;
}

static int acquire(HANDLE *handle,const struct folders *dirs,enum entry leaf,int change,const uint64_t *stamp) {
  int directory=leaf==STAGE;
  DWORD access=FILE_READ_ATTRIBUTES|SYNCHRONIZE|(change ? DELETE : 0);
  if(directory) access|=FILE_TRAVERSE;
  else if(!change) access|=FILE_READ_DATA;
  DWORD share=FILE_SHARE_READ|(directory ? FILE_SHARE_WRITE : 0);
  DWORD options=FILE_OPEN_REPARSE_POINT|FILE_SYNCHRONOUS_IO_NONALERT|
    (directory ? FILE_DIRECTORY_FILE : FILE_NON_DIRECTORY_FILE);
  USHORT bytes=(USHORT)(wcslen(names[leaf])*sizeof(wchar_t));
  UNICODE_STRING name={bytes,bytes,(wchar_t *)names[leaf]};
  OBJECT_ATTRIBUTES attributes;
  InitializeObjectAttributes(&attributes,&name,0,root(dirs,leaf),NULL);
  IO_STATUS_BLOCK io={0};
  HANDLE opened;
  // Only synchronous completion confirms the handle. On error, the
  // output of NtOpenFile cannot be used even for cleanup.
  if(NtOpenFile(&opened,access,&attributes,&io,share,options)!=0) return FALSE;
  *handle=opened;
  return verified(opened,directory,stamp);
}

static int move_to_empty(HANDLE h,const struct folders *dirs,enum entry target) {
  const wchar_t *to=names[target];
  DWORD bytes=(DWORD)(wcslen(to)*sizeof(wchar_t));
  DWORD size=(DWORD)sizeof(FILE_RENAME_INFORMATION)+bytes;
  FILE_RENAME_INFORMATION *rename=calloc(1,size);
  if(!rename) return FALSE;
  rename->ReplaceIfExists=FALSE;
  rename->RootDirectory=root(dirs,target);
  rename->FileNameLength=bytes;
  memcpy(rename->FileName,to,bytes+sizeof(wchar_t));
  IO_STATUS_BLOCK io={0};
  int done=NtSetInformationFile(h,&io,rename,size,FileRenameInformation)==0;
  free(rename);
  return done;
}

// All steps require the app folder's original dev, ino and birthtimeNs.
// After ready, supply the same fields for the stage too. The stage can
// move intact into an unrelated folder between calls.
// Each file (source first, then witness) adds the same identity followed by
// size, mtimeNs and ctimeNs. A failed move can have changed the names if
// the final timestamp query or a close failed. Never retry by path.
static int placement(const wchar_t *verb,const wchar_t *scr,const uint64_t *marks,size_t count,uint64_t *moved) {
  const struct step *op=NULL;
  for(size_t i=0;i<sizeof(steps)/sizeof(steps[0]);i++) if(!wcscmp(verb,steps[i].verb)) op=&steps[i];
  if(!op) return FALSE;
  size_t need=op->source==NONE ? 0 : op->source==STAGE ? 3 : op->witness!=NONE ? 15 : 9;
  wchar_t path[PATH_CAP];
  if(count!=3+need || !folder_path(path,scr)) return FALSE;
  struct folders dirs={INVALID_HANDLE_VALUE,INVALID_HANDLE_VALUE};
  HANDLE source=INVALID_HANDLE_VALUE,current=INVALID_HANDLE_VALUE;
  int done=FALSE;
  // Hold both directories against rename. Traverse and attribute access
  // allow the system to open the destination for a relative rename.
  dirs.parent=CreateFileW(path,FILE_TRAVERSE|FILE_READ_ATTRIBUTES,FILE_SHARE_READ|FILE_SHARE_WRITE,
    NULL,OPEN_EXISTING,FILE_FLAG_OPEN_REPARSE_POINT|FILE_FLAG_BACKUP_SEMANTICS,NULL);
  if(!verified(dirs.parent,TRUE,marks)) goto finish;
  marks+=3;
  if(op->source==NONE) { done=TRUE; goto finish; }
  if(!acquire(&dirs.stage,&dirs,STAGE,op->source==STAGE,marks)) goto finish;
  if(op->source!=STAGE && !acquire(&source,&dirs,op->source,TRUE,marks+3)) goto finish;
  if(op->witness!=NONE && !acquire(&current,&dirs,op->witness,FALSE,marks+9)) goto finish;
  if(op->target!=NONE) {
    if(move_to_empty(source,&dirs,op->target)) {
      *moved=changed_ns(source);
      done=*moved!=0;
    }
  } else if(op->source==STAGE) {
    FILE_DISPOSITION_INFO disposition={TRUE};
    done=SetFileInformationByHandle(dirs.stage,FileDispositionInfo,&disposition,sizeof disposition);
  } else {
    // A staging link can refer to the running executable. Unlink this
    // name on handle close. If unsupported, leave it for recovery.
    // https://learn.microsoft.com/windows-hardware/drivers/ddi/ntddk/ns-ntddk-_file_disposition_information_ex
    FILE_DISPOSITION_INFO_EX disposition={FILE_DISPOSITION_FLAG_DELETE|FILE_DISPOSITION_FLAG_POSIX_SEMANTICS};
    done=SetFileInformationByHandle(source,FileDispositionInfoEx,&disposition,sizeof disposition);
  }
finish:
  // Close the source before releasing the verified current file.
  if(source!=INVALID_HANDLE_VALUE && !CloseHandle(source)) done=FALSE;
  if(current!=INVALID_HANDLE_VALUE && !CloseHandle(current)) done=FALSE;
  if(dirs.stage!=INVALID_HANDLE_VALUE && !CloseHandle(dirs.stage)) done=FALSE;
  if(dirs.parent!=INVALID_HANDLE_VALUE && !CloseHandle(dirs.parent)) done=FALSE;
  return done;
}
