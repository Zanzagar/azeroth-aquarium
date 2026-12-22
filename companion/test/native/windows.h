// Linux test double for the narrow Windows API used by the binding.
// No host filesystem operation. Even the parent handle is distinct from NULL.

#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#define NEED(ok) do { if(!(ok)) { fprintf(stderr,"Unexpected handle operation at %d\n",__LINE__); exit(1); } } while(0)
typedef int BOOL;
typedef uint32_t DWORD;
typedef DWORD *HANDLE;
#define INVALID_HANDLE_VALUE ((HANDLE)(intptr_t)-1)
typedef void *HMODULE, *FARPROC;
typedef struct { DWORD dwLowDateTime, dwHighDateTime; } FILETIME;
typedef struct {
  DWORD dwVolumeSerialNumber, nFileIndexHigh, nFileIndexLow, nNumberOfLinks;
  DWORD dwFileAttributes, nFileSizeHigh, nFileSizeLow;
  FILETIME ftCreationTime, ftLastWriteTime;
} BY_HANDLE_FILE_INFORMATION;
enum { FileBasicInfo=0 };
typedef struct { struct { int64_t QuadPart; } ChangeTime; } FILE_BASIC_INFO;
typedef struct { int DeleteFile; } FILE_DISPOSITION_INFO;
typedef struct { DWORD Flags; } FILE_DISPOSITION_INFO_EX;
enum { FileDispositionInfoEx=21, FILE_DISPOSITION_FLAG_DELETE=1, FILE_DISPOSITION_FLAG_POSIX_SEMANTICS=2 };
enum { FALSE, TRUE, DELETE=1, FILE_READ_ATTRIBUTES=2, FILE_SHARE_READ=4, FILE_SHARE_WRITE=8,
       FILE_FLAG_OPEN_REPARSE_POINT=16, FILE_ATTRIBUTE_DIRECTORY=32, FILE_ATTRIBUTE_REPARSE_POINT=64,
       FILE_FLAG_BACKUP_SEMANTICS=128, FILE_TRAVERSE=512, FILE_READ_DATA=256, SYNCHRONIZE=1024,
       FileDispositionInfo=4, FILE_TYPE_DISK=1, OPEN_EXISTING=9 };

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

// Parent, stage, saver, previous, new and failed respectively.
static DWORD held[6];
static int observed[6];
static int index_of(HANDLE handle) {
  for(int i=0;i<6;i++) if(handle==&held[i] && held[i]) return i;
  NEED(FALSE);
  return -1;
}
static int fault(const char *name) { const char *v=getenv("PLACEMENT_FAULT"); return v && !strcmp(v,name); }
static HANDLE CreateFileW(const wchar_t *name,DWORD access,DWORD share,void *sa,DWORD how,DWORD flags,void *tmpl) {
  NEED(!fault("no-open") && !held[0] && !wcscmp(name,L"C:\\Links\\Tank"));
  NEED(!sa && !tmpl && how==OPEN_EXISTING);
  NEED(flags==(FILE_FLAG_OPEN_REPARSE_POINT|FILE_FLAG_BACKUP_SEMANTICS));
  NEED(share==(FILE_SHARE_READ|FILE_SHARE_WRITE));
  NEED(access==(FILE_TRAVERSE|FILE_READ_ATTRIBUTES));
  held[0]=access;
  return &held[0];
}
static BOOL GetVolumeInformationByHandleW(HANDLE h,wchar_t *a,DWORD b,DWORD *c,DWORD *d,DWORD *e,wchar_t *fs,DWORD cap) {
  NEED(index_of(h)>=0 && !a && !b && !c && !d && !e && cap>=5);
  memcpy(fs, fault("refs") ? L"ReFS" : L"NTFS", 5*sizeof(wchar_t));
  return !fault("volume");
}
static int GetFileType(HANDLE h) { NEED(index_of(h)>=0); return fault("pipe") ? 0 : FILE_TYPE_DISK; }
static FILETIME time_of(uint64_t ticks) {
  ticks+=116444736000000000ull;
  return (FILETIME){(DWORD)ticks,(DWORD)(ticks>>32)};
}
static BOOL GetFileInformationByHandle(HANDLE handle,BY_HANDLE_FILE_INFORMATION *i) {
  int h=index_of(handle);
  observed[h]=1;
  int id=(h==2 && fault("published")) ? 4 : (h==3 ? 2 : (h==5 ? 4 : h));
  i->dwVolumeSerialNumber=12;
  i->nFileIndexHigh=2;
  // The whole stage can move with its contents before the first open.
  i->nFileIndexLow=(h==0 && fault("other-folder")) ? 100 : id+1;
  i->nNumberOfLinks=fault("third") ? 3 : (id==4 ? 2 : 1);
  i->ftCreationTime=time_of(17000000000000000ull+id);
  i->ftLastWriteTime=time_of(17000000001000000ull+id);
  i->nFileSizeHigh=1;
  i->nFileSizeLow=id+30;
  i->dwFileAttributes=h<2 ? FILE_ATTRIBUTE_DIRECTORY : 0;
  if((h==0 && fault("parent")) || (h==1 && fault("stage")) || (h==4 && fault("link")))
    i->dwFileAttributes|=FILE_ATTRIBUTE_REPARSE_POINT;
  if(h==4 && fault("dir")) i->dwFileAttributes|=FILE_ATTRIBUTE_DIRECTORY;
  return !fault("query");
}
static HANDLE moved;
static inline BOOL GetFileInformationByHandleEx(HANDLE h,int kind,void *data,DWORD size) {
  NEED(!moved || moved==h);
  NEED(index_of(h)>=0 && kind==FileBasicInfo && size==sizeof(FILE_BASIC_INFO));
  FILE_BASIC_INFO *i=data;
  i->ChangeTime.QuadPart=116444736000000000ll+17000000002000000ll+(moved ? 2 : 0);
  return !fault("change") && !(fault("after-move") && moved);
}
static BOOL SetFileInformationByHandle(HANDLE handle,int kind,void *data,DWORD bytes) {
  int h=index_of(handle);
  NEED((held[h]&DELETE) && held[0] && held[1] && h!=2);
  if(h==3 || h==5) NEED(held[2] && !(held[2]&DELETE));
  fprintf(stderr,"dispose %d\n",h);
  if(kind==FileDispositionInfo) {
    FILE_DISPOSITION_INFO *d=data;
    NEED(d->DeleteFile && bytes==sizeof(*d));
    // Each of these names can link the mapped executable.
    if(fault("mapped") && (h==4 || h==5)) return FALSE;
    NEED(h==1);
  } else {
    FILE_DISPOSITION_INFO_EX *d=data;
    NEED(kind==FileDispositionInfoEx && h>=3 && bytes==sizeof(*d));
    NEED(d->Flags==(FILE_DISPOSITION_FLAG_DELETE|FILE_DISPOSITION_FLAG_POSIX_SEMANTICS));
    if(fault("unsupported")) return FALSE;
  }
  return TRUE;
}
static BOOL CloseHandle(HANDLE handle) {
  int h=index_of(handle);
  // Close the changing file before its witness, and the stage before the parent.
  if(h<2) {
    for(int i=h+1;i<6;i++) NEED(!held[i]);
  } else if(!(held[h]&DELETE)) {
    for(int i=2;i<6;i++) NEED(!(held[i]&DELETE));
  }
  moved=0;
  held[h]=0;
  observed[h]=0;
  return !(h==1 && fault("close"));
}
