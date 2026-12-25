// A small NTFS in memory for the Windows calls the placement helper makes, so its real code runs on Linux.
// No call reaches the host's files. The disk is made anew each time the app folder is opened and described on stderr when
// that folder's handle closes, which must be the last one.
//
// The rules come from Microsoft's documents, unless another source is named. Measured: on Windows 11 build 26300, on NTFS, on
// 2026-12-25, by the helper's own code on files made for it.
// - share modes, and no write access to a running or read-only file: CreateFileW, "File Security and Access Rights". Measured
//   for a running one;
// - a rename settles ChangeTime only as its handle closes: MS-FSA 2.1.5.15, note 187. Measured, the new time showed at once.
//   This disk keeps the documented rule, and the helper must need neither;
// - a file renamed to a name used seconds ago takes that name's old creation time ("tunneling"), and a link does not: measured,
//   and for the rename KB 172190. no-tunnel and tunnel-links model the other cases;
// - a share mode covers reading and writing of the file under all its names (MS-FSA 2.1.5.1.2.2), but deleting and moving only
//   for the name it was opened by: measured; see IoCheckLinkShareAccess;
// - a deleted name goes when the handle that deleted it closes: FILE_DISPOSITION_INFORMATION_EX;
// - the last name of a running program cannot be deleted, another of its names can: measured, as in OSR's deleteex and Cygwin.
//
// PLACEMENT holds words. The disk: running, readonly, readonly-app, foreign-app, held-app, refs, fat32, exfat, pipe, junction, link, dir, gone, leftover. A stamp that no longer
// fits: other-folder, other-old, other-app. fail=N, fail2=N: that call fails and does nothing. intruder=N, rival=N, deleter=N, remover=N:
// before that call another program puts its own file at the .scr name, another copy of the app links the program there, or
// someone deletes the .exe name or the .scr, each if Windows would let it. unread-late, cut-short: only its first part can be read, or is there. unlinkable, unreadable, stuck: the program's file cannot get the
// .scr name, be read there, or lose it again. unread, unreads=N: it opens there but cannot be read, always or N times. unstartable: it opens there for reading only. old-refused, old-shared, old-unread, old-unstartable: the same of the older file. scan=N, away=N: it opens there, or the older
// file is put back, after N refusals.
// With scanner those refusals are sharing violations. unclosed: closing the older file fails and its name stays. stopped: the program does not run.
// long: a folder whose long name ends in x.
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#define NEED(ok) do { if(!(ok)) { fprintf(stderr,"Unexpected use of the disk at %d\n",__LINE__); exit(1); } } while(0)
typedef int BOOL;
typedef uint32_t DWORD;
typedef uint16_t USHORT;
typedef uint32_t ULONG;
typedef int NTSTATUS, FILE_INFORMATION_CLASS;
typedef struct open_file *HANDLE;
#define INVALID_HANDLE_VALUE ((HANDLE)(intptr_t)-1)
typedef void *HMODULE, *FARPROC;
typedef struct { DWORD dwLowDateTime, dwHighDateTime; } FILETIME;
typedef struct {
  DWORD dwVolumeSerialNumber, nFileIndexHigh, nFileIndexLow, nNumberOfLinks;
  DWORD dwFileAttributes, nFileSizeHigh, nFileSizeLow;
  FILETIME ftCreationTime, ftLastWriteTime;
} BY_HANDLE_FILE_INFORMATION;
typedef struct { struct { int64_t QuadPart; } ChangeTime; } FILE_BASIC_INFO;
typedef struct { DWORD Flags; } FILE_DISPOSITION_INFO_EX;
enum { FALSE, TRUE };
enum { FileBasicInfo=0, FileDispositionInfoEx=21, FILE_DISPOSITION_FLAG_DELETE=1, FILE_DISPOSITION_FLAG_POSIX_SEMANTICS=2 };
enum { FILE_READ_DATA=1, FILE_WRITE_DATA=2, FILE_EXECUTE=0x20, FILE_TRAVERSE=0x20, FILE_READ_ATTRIBUTES=0x80, FILE_WRITE_ATTRIBUTES=0x100,
       DELETE=0x10000, SYNCHRONIZE=0x100000, FILE_GENERIC_READ=0x120089, FILE_GENERIC_EXECUTE=0x1200A0, FILE_SHARE_READ=1, FILE_SHARE_WRITE=2, FILE_SHARE_DELETE=4,
       FILE_ATTRIBUTE_READONLY=1, FILE_ATTRIBUTE_DIRECTORY=0x10, FILE_ATTRIBUTE_REPARSE_POINT=0x400,
       FILE_FLAG_OPEN_REPARSE_POINT=0x200000, FILE_FLAG_BACKUP_SEMANTICS=0x2000000, FILE_TYPE_DISK=1, OPEN_EXISTING=3 };

static HMODULE GetModuleHandleW(void *name) { NEED(!name); return (void *)1; }
static FARPROC GetProcAddress(HMODULE h,const char *name) { NEED(h); return dlsym(RTLD_DEFAULT,name); }
// Linux wchar_t is 32-bit in libc. Build this fixture with -fshort-wchar.
static size_t count16(const wchar_t *s) { size_t n=0; while(s[n]) n++; return n; }
static int compare16(const wchar_t *a,const wchar_t *b) {
  while(*a && *a==*b) { a++; b++; }
  return *a-*b;
}
static const wchar_t *first16(const wchar_t *s,int c) { for(;*s;s++) if(*s==c) return s; return NULL; }
static const wchar_t *last16(const wchar_t *s,int c) {
  const wchar_t *found=NULL;
  for(;*s;s++) if(*s==c) found=s;
  return found;
}
static const wchar_t *substring16(const wchar_t *s,const wchar_t *part) {
  for(;*s;s++) {
    size_t n=0;
    while(part[n] && s[n]==part[n]) n++;
    if(!part[n]) return s;
  }
  return NULL;
}
#define wcslen count16
#define wcscmp compare16
#define wcschr first16
#define wcsrchr last16
#define wcsstr substring16

enum file { FOLDER, OLD, APP, THEIRS, EARLIER, FILES, NOTHING=-1 };
enum name { AT_SCR, AT_PREVIOUS, AT_EXE, NAMES };
static const wchar_t *const entries[NAMES]={L"Azeroth Aquarium.scr",L"Azeroth Aquarium.scr.previous",L"AzerothAquarium.exe"};
struct record { uint64_t born, changed; DWORD attributes, links; int running; };
struct open_file { int used, file, name, dropped; DWORD access, share, read; uint64_t settles; };
static struct record files[FILES];
static int disk[NAMES];
static uint64_t vacated[NAMES]; // the creation time that a name's last file had
static struct open_file opened[8];
static uint64_t now16;
static int calls, queried, landed, away, scan, unreads;

static int word(const char *name) {
  const char *all=getenv("PLACEMENT");
  size_t n=strlen(name);
  for(const char *at=all; at && (at=strstr(at,name)); at+=n)
    if((at==all || at[-1]==' ') && (!at[n] || at[n]==' ')) return TRUE;
  return FALSE;
}
static int number(const char *name) {
  const char *all=getenv("PLACEMENT"), *at=all ? strstr(all,name) : NULL;
  return at ? atoi(at+strlen(name)) : 0;
}
static void vacate(int name) { vacated[name]=files[disk[name]].born; disk[name]=NOTHING; }
static void arrive(int file,int name,int linked) {
  NEED(disk[name]==NOTHING);
  if(vacated[name] && !word("no-tunnel") && (!linked || word("tunnel-links"))) files[file].born=vacated[name];
  disk[name]=file;
}
// Whether Windows would let someone else delete or replace this name: only if every handle opened by it shares that.
static int loose(int name) {
  for(int i=0;i<8;i++) if(opened[i].used && opened[i].file==disk[name] && opened[i].name==name && !(opened[i].share&FILE_SHARE_DELETE) &&
    (opened[i].access&(FILE_READ_DATA|FILE_EXECUTE|FILE_WRITE_DATA|DELETE))) return FALSE;
  return TRUE;
}
static void remove_name(int name) { files[disk[name]].links--; vacate(name); }
static void intrude(void) {
  int file=disk[AT_SCR];
  if(calls==number("deleter=") && loose(AT_EXE) && files[APP].links>1) remove_name(AT_EXE);
  if(calls==number("remover=") && file!=NOTHING && loose(AT_SCR)) { remove_name(AT_SCR); landed=3; return; }
  if(calls==number("rival=") && file==NOTHING) {
    arrive(APP,AT_SCR,TRUE);
    files[APP].links++;
    files[APP].changed=17000000002000000ull+ ++now16;
    landed=2;
  }
  if(calls!=number("intruder=") || (file!=NOTHING && !loose(AT_SCR))) return;
  if(file!=NOTHING) remove_name(AT_SCR);
  disk[AT_SCR]=THEIRS;
  landed=TRUE;
}
// Every call that can be refused comes through here first.
static int refused(void) {
  calls++;
  intrude();
  return calls==number("fail=") || calls==number("fail2=");
}
static void format_disk(void) {
  now16=1000; calls=queried=landed=0; away=number("away="); scan=number("scan="); unreads=number("unreads=");
  for(int i=0;i<FILES;i++) files[i]=(struct record){.born=17000000000000000ull+i,.changed=17000000002000000ull+i,.links=1};
  files[FOLDER].attributes=FILE_ATTRIBUTE_DIRECTORY|(word("junction") ? FILE_ATTRIBUTE_REPARSE_POINT : 0);
  files[APP].running=!word("stopped");
  files[THEIRS].links=2; // it has a name elsewhere too
  files[OLD].running=word("running");
  if(word("readonly")) files[OLD].attributes=FILE_ATTRIBUTE_READONLY;
  if(word("readonly-app")) files[APP].attributes=FILE_ATTRIBUTE_READONLY;
  if(word("link")) files[OLD].attributes=FILE_ATTRIBUTE_REPARSE_POINT;
  if(word("dir")) files[OLD].attributes=FILE_ATTRIBUTE_DIRECTORY;
  disk[AT_SCR]=word("gone") ? NOTHING : OLD;
  disk[AT_PREVIOUS]=word("leftover") ? EARLIER : NOTHING;
  disk[AT_EXE]=APP;
  memset(vacated,0,sizeof vacated);
}
static struct open_file *at(HANDLE h) {
  NEED(h>=opened && h<opened+8 && h->used);
  return h;
}
static HANDLE open_record(int file,int name,DWORD access,DWORD share) {
  // Only reading, writing and deleting are shared or refused. Attributes are not.
  static const DWORD kinds[][2]={{FILE_READ_DATA|FILE_EXECUTE,FILE_SHARE_READ},{FILE_WRITE_DATA,FILE_SHARE_WRITE},{DELETE,FILE_SHARE_DELETE}};
  for(int i=0;i<8;i++) if(opened[i].used && opened[i].file==file) for(int k=0;k<3;k++) {
    if(kinds[k][0]==DELETE && opened[i].name!=name) continue;
    if((access&kinds[k][0]) && !(opened[i].share&kinds[k][1]) && (opened[i].access&(FILE_READ_DATA|FILE_EXECUTE|FILE_WRITE_DATA|DELETE))) return NULL;
    if((opened[i].access&kinds[k][0]) && !(share&kinds[k][1]) && (access&(FILE_READ_DATA|FILE_EXECUTE|FILE_WRITE_DATA|DELETE))) return NULL;
  }
  for(int i=0;i<8;i++) if(!opened[i].used) {
    opened[i]=(struct open_file){TRUE,file,name,FALSE,access,share,0,0};
    return &opened[i];
  }
  NEED(FALSE);
  return NULL;
}
static HANDLE CreateFileW(const wchar_t *path,DWORD access,DWORD share,void *sa,DWORD how,DWORD flags,void *tmpl) {
  for(int i=0;i<8;i++) NEED(!opened[i].used);
  NEED((!wcscmp(path,L"C:\\Links\\Tank") || !wcscmp(path,L"C:\\") || (word("long") && path[wcslen(path)-1]=='x')) && !sa && !tmpl && how==OPEN_EXISTING);
  NEED(flags==(FILE_FLAG_OPEN_REPARSE_POINT|FILE_FLAG_BACKUP_SEMANTICS));
  // Lookups below this handle need FILE_TRAVERSE. Others may change the folder's entries, but not move or delete it.
  NEED(share==(FILE_SHARE_READ|FILE_SHARE_WRITE) && access==(FILE_TRAVERSE|FILE_READ_ATTRIBUTES));
  format_disk();
  if(refused()) return INVALID_HANDLE_VALUE;
  return open_record(FOLDER,-1,access,share);
}
static BOOL GetVolumeInformationByHandleW(HANDLE h,wchar_t *a,DWORD b,DWORD *c,DWORD *d,DWORD *e,wchar_t *fs,DWORD cap) {
  at(h);
  NEED(!a && !b && !c && !d && !e && cap>=5);
  const wchar_t *kind=word("refs") ? L"ReFS" : word("fat32") ? L"FAT32" : word("exfat") ? L"exFAT" : L"NTFS";
  memcpy(fs,kind,(wcslen(kind)+1)*sizeof(wchar_t));
  return !refused();
}
static int GetFileType(HANDLE h) { at(h); return word("pipe") ? 3 : FILE_TYPE_DISK; }
static FILETIME time_of(uint64_t ticks) {
  ticks+=116444736000000000ull;
  return (FILETIME){(DWORD)ticks,(DWORD)(ticks>>32)};
}
static BOOL GetFileInformationByHandle(HANDLE handle,BY_HANDLE_FILE_INFORMATION *i) {
  struct open_file *h=at(handle);
  NEED(h->access&FILE_READ_ATTRIBUTES);
  int off=(h->file==FOLDER && word("other-folder")) || (h->file==OLD && word("other-old")) || (h->file==APP && word("other-app"));
  *i=(BY_HANDLE_FILE_INFORMATION){12,2,(DWORD)(h->file+1+off*100),files[h->file].links,files[h->file].attributes,
    0,(DWORD)(100000+h->file),time_of(files[h->file].born),time_of(17000000001000000ull+h->file)};
  if(!refused()) return TRUE;
  queried=TRUE; // a question that failed, not a right that was refused
  memset(i,0xA5,sizeof *i);
  return FALSE;
}
static BOOL GetFileInformationByHandleEx(HANDLE handle,int kind,void *data,DWORD size) {
  NEED(kind==FileBasicInfo && size==sizeof(FILE_BASIC_INFO) && (at(handle)->access&FILE_READ_ATTRIBUTES));
  ((FILE_BASIC_INFO *)data)->ChangeTime.QuadPart=(int64_t)(116444736000000000ull+files[at(handle)->file].changed);
  if(!refused()) return TRUE;
  queried=TRUE;
  memset(data,0xA5,size);
  return FALSE;
}
static BOOL SetFileInformationByHandle(HANDLE handle,int kind,void *data,DWORD bytes) {
  struct open_file *h=at(handle);
  struct record *r=&files[h->file];
  NEED(kind==FileDispositionInfoEx && bytes==sizeof(FILE_DISPOSITION_INFO_EX) && (h->access&DELETE));
  // FORCE_IMAGE_SECTION_CHECK would refuse every name of a running program.
  NEED(((FILE_DISPOSITION_INFO_EX *)data)->Flags==(FILE_DISPOSITION_FLAG_DELETE|FILE_DISPOSITION_FLAG_POSIX_SEMANTICS));
  if(refused() || (h->file==APP && word("stuck")) || (r->running && r->links==1) || (r->attributes&FILE_ATTRIBUTE_READONLY)) return FALSE;
  NEED(h->name>=0 && disk[h->name]==h->file);
  h->dropped=TRUE;
  return TRUE;
}
static BOOL ReadFile(HANDLE handle,void *data,DWORD bytes,DWORD *got,void *overlapped) {
  struct open_file *h=at(handle);
  NEED((h->access&FILE_READ_DATA) && bytes && got && !overlapped);
  *got=0;
  int bad=h->name==AT_SCR && h->file==APP;
  if(refused() || (bad && (word("unread") || (h->read && word("unread-late")) || unreads-->0)) || (h->file==OLD && word("old-unread"))) return FALSE;
  DWORD left=100000+h->file-h->read;
  if(bad && word("cut-short")) left=h->read ? 0 : 5;
  *got=left<bytes ? left : bytes;
  memset(data,'M',*got);
  h->read+=*got;
  return TRUE;
}
static void Sleep(DWORD ms) { NEED(ms && ms<=100); }
static BOOL CloseHandle(HANDLE handle) {
  struct open_file *h=at(handle);
  // A deleted name goes only now, so the others get a moment here too. It counts as a call, but fail=N does nothing to it.
  if(h->dropped) { calls++; intrude(); }
  if(h->settles) files[h->file].changed=h->settles;
  if(h->dropped && h->file==OLD && word("unclosed")) { h->used=FALSE; return FALSE; }
  if(h->dropped) { NEED(disk[h->name]==h->file); remove_name(h->name); files[h->file].changed=17000000002000000ull+ ++now16; }
  h->used=FALSE;
  if(h->file==FOLDER) {
    for(int i=0;i<8;i++) NEED(!opened[i].used);
    fprintf(stderr,"%d %d %d %d %d %d\n",calls,disk[AT_SCR],disk[AT_PREVIOUS],disk[AT_EXE],landed,queried);
  }
  return TRUE;
}
