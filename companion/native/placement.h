// Give the running AzerothAquarium.exe a second name, Azeroth Aquarium.scr (a hard link in its own folder), in one call. An older
// .scr there is moved aside first, and deleted once the new one has been read.
//
// The files are opened and checked before the first change and stay open through it, so no step relies on a path or on what a
// file says after a move. A file renamed to a name used seconds ago takes that name's old creation time (Microsoft KB 172190,
// "tunneling"; measured on Windows 11 build 26300 on 2026-12-25), and a rename's ChangeTime is promised only once the renaming
// handle has closed. Receipts carried from one move to the next would fail.
// https://learn.microsoft.com/openspecs/windows_protocols/ms-fsa/4e3695bd-7574-4f24-a223-b4679c065b63 (note 187)
// https://learn.microsoft.com/windows/win32/sysinfo/file-times
//
// Nothing here replaces a file, takes a name from the caller, or deletes by path.
#include <stdlib.h>
#include <string.h>

enum entry { SAVER, PREVIOUS, PROGRAM };
static const wchar_t *const names[]={L"Azeroth Aquarium.scr",L"Azeroth Aquarium.scr.previous",L"AzerothAquarium.exe"};

// What this call did. Another copy of the app may act before the caller hears of it, so the caller looks again.
// UNCHANGED, UNSUPPORTED, BUSY and DENIED: it touched nothing. UNSUPPORTED: not an NTFS disk, or not a plain local path short enough. BUSY: the older .scr runs, or one of the files is open elsewhere. DENIED: one
// of them is read-only, not ours to write, or cannot be read. UNCHANGED: something else does not fit.
// DONE: it read the .scr, and the older file it replaced is gone. KEPT: the same, but that file stays at PREVIOUS.
// RESTORED: the older file is back at its name. BACKUP: it did not end well. An older file it moved stays at PREVIOUS. The .scr
// is missing, not ours, or the program's though this call could not read it.
enum outcome { UNCHANGED, UNSUPPORTED, BUSY, DENIED, DONE, KEPT, RESTORED, BACKUP };

#define PATH_CAP 260
#define REFUSED ((NTSTATUS)0xC0000022) // STATUS_ACCESS_DENIED
#define TAKEN ((NTSTATUS)0xC0000035) // STATUS_OBJECT_NAME_COLLISION
#define SHARED ((NTSTATUS)0xC0000043) // STATUS_SHARING_VIOLATION
// Only the app folder is opened by path: a plain local one. longer: whether .previous must fit in it too.
static int folder_path(wchar_t *path,const wchar_t *scr,int longer) {
  size_t n=wcslen(scr);
  if(n+(longer ? sizeof(L".previous")/sizeof(wchar_t) : 1)>PATH_CAP) return FALSE;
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
static int same_time(uint64_t ticks,uint64_t ns) {
  return ns && ns%100==0 && ticks==116444736000000000ull+ns/100;
}

// The caller's marks, as Node reads them: dev, ino and birthtimeNs of a folder, then size, mtimeNs and ctimeNs of a file.
enum { DEV, INO, BORN, BYTES, WRITTEN, CHANGED, FILE_MARKS };
// Whether the handle is on the marked file, whatever its creation and change times say now.
static int is_file(HANDLE h,const uint64_t *mark) {
  BY_HANDLE_FILE_INFORMATION i={0};
  return GetFileInformationByHandle(h,&i) &&
    !(i.dwFileAttributes&(FILE_ATTRIBUTE_REPARSE_POINT|FILE_ATTRIBUTE_DIRECTORY)) &&
    mark[INO] && i.dwVolumeSerialNumber==mark[DEV] && pair64(i.nFileIndexHigh,i.nFileIndexLow)==mark[INO] &&
    pair64(i.nFileSizeHigh,i.nFileSizeLow)==mark[BYTES] &&
    same_time(pair64(i.ftLastWriteTime.dwHighDateTime,i.ftLastWriteTime.dwLowDateTime),mark[WRITTEN]);
}
// Whether it is untouched since the caller read it. ChangeTime is Node's ctime.
static int untouched(HANDLE h,const uint64_t *mark) {
  BY_HANDLE_FILE_INFORMATION i={0};
  FILE_BASIC_INFO basic={0};
  return is_file(h,mark) && GetFileInformationByHandle(h,&i) &&
    same_time(pair64(i.ftCreationTime.dwHighDateTime,i.ftCreationTime.dwLowDateTime),mark[BORN]) &&
    GetFileInformationByHandleEx(h,FileBasicInfo,&basic,sizeof basic) && basic.ChangeTime.QuadPart>0 &&
    same_time((uint64_t)basic.ChangeTime.QuadPart,mark[CHANGED]);
}
static int is_folder(HANDLE h,const uint64_t *mark) {
  BY_HANDLE_FILE_INFORMATION i={0};
  return GetFileInformationByHandle(h,&i) &&
    (i.dwFileAttributes&(FILE_ATTRIBUTE_REPARSE_POINT|FILE_ATTRIBUTE_DIRECTORY))==FILE_ATTRIBUTE_DIRECTORY &&
    mark[INO] && i.dwVolumeSerialNumber==mark[DEV] && pair64(i.nFileIndexHigh,i.nFileIndexLow)==mark[INO] &&
    same_time(pair64(i.ftCreationTime.dwHighDateTime,i.ftCreationTime.dwLowDateTime),mark[BORN]);
}

// A junction above the folder can change during the call. Every name is looked up in the folder that is held open.
// https://learn.microsoft.com/windows/win32/api/winternl/nf-winternl-ntopenfile
static NTSTATUS open_entry(HANDLE *h,HANDLE folder,enum entry name,DWORD access) {
  USHORT bytes=(USHORT)(wcslen(names[name])*sizeof(wchar_t));
  UNICODE_STRING leaf={bytes,bytes,(wchar_t *)names[name]};
  OBJECT_ATTRIBUTES attributes;
  InitializeObjectAttributes(&attributes,&leaf,0,folder,NULL);
  IO_STATUS_BLOCK io={0};
  HANDLE opened;
  // Others may only read the file, whatever name they use. Nobody can move or delete the name it is opened by. Its other names
  // are not protected: Windows shares that by name (measured on Windows 11 on 2026-12-25; IoCheckLinkShareAccess).
  NTSTATUS status=NtOpenFile(&opened,access|FILE_READ_ATTRIBUTES|SYNCHRONIZE,&attributes,&io,FILE_SHARE_READ,
    FILE_OPEN_REPARSE_POINT|FILE_SYNCHRONOUS_IO_NONALERT|FILE_NON_DIRECTORY_FILE);
  // After any other answer than plain success there is no handle, not even one to close.
  *h=status==0 ? opened : INVALID_HANDLE_VALUE;
  return status;
}

// Give the open file another name in its own folder: instead of the one it was opened by, or beside it as a hard link.
// FILE_LINK_INFORMATION is laid out as FILE_RENAME_INFORMATION is.
// https://learn.microsoft.com/windows-hardware/drivers/ddi/ntifs/ns-ntifs-_file_rename_information
// https://learn.microsoft.com/windows-hardware/drivers/ddi/ntifs/ns-ntifs-_file_link_information
static NTSTATUS name_it(HANDLE h,enum entry name,FILE_INFORMATION_CLASS how) {
  union { FILE_RENAME_INFORMATION info; unsigned char room[sizeof(FILE_RENAME_INFORMATION)+64*sizeof(wchar_t)]; } to;
  DWORD bytes=(DWORD)(wcslen(names[name])*sizeof(wchar_t));
  memset(&to,0,sizeof to);
  to.info.ReplaceIfExists=FALSE;
  to.info.FileNameLength=bytes;
  memcpy(to.info.FileName,names[name],bytes);
  IO_STATUS_BLOCK io={0};
  return NtSetInformationFile(h,&io,&to,(ULONG)(sizeof(FILE_RENAME_INFORMATION)+bytes),how);
}

// Delete the name this handle has. With the POSIX flag it goes when the handle closes, whoever else has the file open. The older
// way of asking (FileDispositionInfo) is refused for every name of a running program, this one only for the last (OSR's deleteex).
// https://learn.microsoft.com/windows-hardware/drivers/ddi/ntddk/ns-ntddk-_file_disposition_information_ex
static int drop_name(HANDLE h) {
  FILE_DISPOSITION_INFO_EX info={FILE_DISPOSITION_FLAG_DELETE|FILE_DISPOSITION_FLAG_POSIX_SEMANTICS};
  return !!SetFileInformationByHandle(h,FileDispositionInfoEx,&info,sizeof info);
}

static enum outcome reason(NTSTATUS status) { return status==SHARED ? BUSY : status==REFUSED ? DENIED : UNCHANGED; }

static int close(HANDLE h) { return h==INVALID_HANDLE_VALUE || CloseHandle(h); }

// Read the file to its end.
static int whole(HANDLE h,uint64_t bytes) {
  unsigned char part[1<<16];
  uint64_t total=0;
  DWORD got;
  do {
    got=0;
    if(!ReadFile(h,part,sizeof part,&got,NULL)) return FALSE;
    total+=got;
  } while(got);
  return total==bytes;
}
// Whether the .scr is the marked file, and can be opened by that name with all that Windows needs to start it and read to its
// end. Opening alone proves little: https://learn.microsoft.com/windows/win32/api/fileapi/nf-fileapi-readfile
// A scanner may refuse a new name for a moment. After that: BUSY or DENIED, and UNCHANGED when it is another file or none.
// After DONE *shown stays open for the caller to close. Until then the .scr keeps its name.
static enum outcome look(HANDLE folder,const uint64_t *file,int (*fits)(HANDLE,const uint64_t *),HANDLE *shown) {
  for(int tries=0;;tries++) {
    HANDLE h;
    enum outcome result=DENIED;
    NTSTATUS status=open_entry(&h,folder,SAVER,FILE_GENERIC_READ|FILE_GENERIC_EXECUTE);
    if(status!=0) result=reason(status);
    else {
      if(!fits(h,file)) result=UNCHANGED;
      else if(whole(h,file[BYTES])) result=DONE;
      else tries+=9; // reading 250 MB again takes longer than asking for a name
      if(result==DONE) *shown=h; else close(h);
    }
    if(result==DONE || result==UNCHANGED || tries>=20) return result;
    Sleep(50);
  }
}
// Take our own link away again, if it is the program's file and not its last name. Only while the older file is held: nobody
// calls the new one checked before that is let go (install.js). -> whether this call took it away.
static int withdraw(HANDLE folder,const uint64_t *program) {
  HANDLE h;
  BY_HANDLE_FILE_INFORMATION i={0};
  int dropped=open_entry(&h,folder,SAVER,DELETE)==0 && is_file(h,program) && GetFileInformationByHandle(h,&i) && i.nNumberOfLinks>1 && drop_name(h);
  return close(h) && dropped;
}
// Put the older file back at its name, unless someone else has taken it.
static int put_back(HANDLE older) {
  for(int tries=0;;tries++) {
    NTSTATUS status=name_it(older,SAVER,FileRenameInformation);
    if(status==0) return TRUE;
    if(status==TAKEN || tries==20) return FALSE;
    Sleep(50);
  }
}

// CHECK looks at the .scr that is there. marks: the folder's three and that file's six. It changes nothing.
// MAKE gives the program the name if nobody has it. marks: the folder's three and the program's six.
// REPLACE does the same in place of an older file. marks: these and the older file's six.
enum task { CHECK, MAKE, REPLACE, TASKS };
enum { FOLDER_MARKS=3, FEW_MARKS=FOLDER_MARKS+FILE_MARKS, ALL_MARKS=FEW_MARKS+FILE_MARKS };
static const struct { const wchar_t *verb; size_t marks; } tasks[TASKS]={{L"check",FEW_MARKS},{L"make",FEW_MARKS},{L"replace",ALL_MARKS}};
static enum outcome place(enum task task,const wchar_t *scr,const uint64_t *marks) {
  const uint64_t *app=marks+FOLDER_MARKS, *old=marks+FEW_MARKS;
  wchar_t path[PATH_CAP];
  if(!folder_path(path,scr,task==REPLACE)) return UNSUPPORTED;
  enum outcome result=UNCHANGED;
  NTSTATUS status;
  HANDLE program=INVALID_HANDLE_VALUE, older=INVALID_HANDLE_VALUE, shown=INVALID_HANDLE_VALUE;
  HANDLE folder=CreateFileW(path,FILE_TRAVERSE|FILE_READ_ATTRIBUTES,FILE_SHARE_READ|FILE_SHARE_WRITE,
    NULL,OPEN_EXISTING,FILE_FLAG_OPEN_REPARSE_POINT|FILE_FLAG_BACKUP_SEMANTICS,NULL);
  if(folder==INVALID_HANDLE_VALUE) return UNCHANGED;
  // Only NTFS has all the rules this relies on (asap-plan.md, supported disks).
  wchar_t kind[32]={0};
  if(GetFileType(folder)!=FILE_TYPE_DISK || !GetVolumeInformationByHandleW(folder,NULL,0,NULL,NULL,NULL,kind,32)) goto finish;
  if(wcscmp(kind,L"NTFS")) { result=UNSUPPORTED; goto finish; }
  if(!is_folder(folder,marks)) goto finish;
  if(task==CHECK) { result=look(folder,app,untouched,&shown); goto finish; }
  // A link is made by a handle that may write attributes. While this one is open nobody can write to the program, or move or
  // delete its own name.
  status=open_entry(&program,folder,PROGRAM,FILE_READ_DATA|FILE_WRITE_ATTRIBUTES);
  if(status!=0) { result=reason(status); goto finish; }
  if(!untouched(program,app)) goto finish;
  // A link shares the read-only attribute, and then could not be taken away again.
  BY_HANDLE_FILE_INFORMATION info={0};
  if(!GetFileInformationByHandle(program,&info)) goto finish;
  if(info.dwFileAttributes&FILE_ATTRIBUTE_READONLY) { result=DENIED; goto finish; }
  if(task==REPLACE) {
    // We never write to the older file. Windows refuses write access to a running one, which could be moved but not deleted
    // afterwards. While this handle is open the file cannot be started, moved or deleted by anyone else either.
    status=open_entry(&older,folder,SAVER,DELETE|FILE_WRITE_DATA);
    if(status!=0) { result=reason(status); goto finish; }
    if(!untouched(older,old) || name_it(older,PREVIOUS,FileRenameInformation)!=0) goto finish;
  }
  // When replacing, there is no .scr from here until the next line returns.
  status=name_it(program,SAVER,FileLinkInformation);
  if(look(folder,app,is_file,&shown)==DONE) {
    // It does not matter who made the link. While it is shown nobody can take it away, so the older file may go. The caller has nothing left to check that could want the older file back.
    result=DONE;
    if(task==REPLACE) {
      // The older file is gone once its handle has closed.
      int dropped=drop_name(older), closed=close(older);
      older=INVALID_HANDLE_VALUE;
      if(!dropped || !closed) result=KEPT;
    }
  } else if(task==REPLACE) {
    // The older file goes back only when no link was made, or when that link was still ours and is gone again, and then only
    // to an empty name.
    result=(status!=0 || withdraw(folder,app)) && put_back(older) ? RESTORED : BACKUP;
  } else {
    // A first link stays, read or not. Another copy may have found it good and deleted an older file for it.
    result=status==0 ? BACKUP : reason(status);
  }
finish:
  close(older);
  close(shown);
  close(program);
  close(folder);
  return result;
}
