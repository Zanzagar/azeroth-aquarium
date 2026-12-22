// Linux double for the native calls. A named entry is resolved against
// the directory object supplied by the caller, including during rename.
typedef uint16_t USHORT;
typedef struct { USHORT Length,MaximumLength; wchar_t *Buffer; } UNICODE_STRING;
typedef struct { HANDLE RootDirectory; UNICODE_STRING *ObjectName; DWORD Attributes; } OBJECT_ATTRIBUTES;
typedef struct { int Status; } IO_STATUS_BLOCK;
typedef struct { int ReplaceIfExists; HANDLE RootDirectory; DWORD FileNameLength; wchar_t FileName[1]; } FILE_RENAME_INFORMATION;
enum { FileRenameInformation=10, FILE_DIRECTORY_FILE=1, FILE_NON_DIRECTORY_FILE=64,
       FILE_OPEN_REPARSE_POINT=0x200000, FILE_SYNCHRONOUS_IO_NONALERT=32, STATUS_PENDING=0x103 };
static void InitializeObjectAttributes(OBJECT_ATTRIBUTES *attr,UNICODE_STRING *name,DWORD flags,HANDLE root,void *sd) {
  NEED(!sd);
  *attr=(OBJECT_ATTRIBUTES){root,name,flags};
}
static int lookup(HANDLE root,const wchar_t *leaf,DWORD bytes) {
  const wchar_t *names[]={NULL,L"Azeroth Aquarium.scr.placing",L"Azeroth Aquarium.scr",
    L"previous.copy",L"new.copy",L"failed.copy"};
  NEED(bytes==wcslen(leaf)*sizeof(wchar_t));
  for(int i=1;i<6;i++) {
    if(wcscmp(leaf,names[i])) continue;
    int parent=i<=2 ? 0 : 1;
    NEED(index_of(root)==parent && observed[parent]);
    return i;
  }
  NEED(FALSE);
  return -1;
}
static int NtOpenFile(HANDLE *out,DWORD access,OBJECT_ATTRIBUTES *attr,IO_STATUS_BLOCK *io,DWORD share,DWORD options) {
  NEED(io && attr->Attributes==0);
  UNICODE_STRING *name=attr->ObjectName;
  NEED(name->MaximumLength>=name->Length);
  int h=lookup(attr->RootDirectory,name->Buffer,name->Length);
  NEED(!held[h] && (h==1 || observed[1]));
  NEED(options==(FILE_OPEN_REPARSE_POINT|FILE_SYNCHRONOUS_IO_NONALERT|
    (h==1 ? FILE_DIRECTORY_FILE : FILE_NON_DIRECTORY_FILE)));
  NEED(share==(h==1 ? FILE_SHARE_READ|FILE_SHARE_WRITE : FILE_SHARE_READ));
  DWORD expected=FILE_READ_ATTRIBUTES|SYNCHRONIZE;
  if(h==1) expected|=FILE_TRAVERSE;
  if(access&DELETE) expected|=DELETE;
  else if(h!=1) expected|=FILE_READ_DATA;
  NEED(access==expected);
  // The out parameter on failure is not a handle owned by this operation.
  *out=NULL;
  if((h==4 && fault("missing")) || (h==1 && fault("no-stage"))) return -1;
  if(h==4 && fault("pending-open")) return STATUS_PENDING;
  held[h]=access;
  *out=&held[h];
  return 0;
}
static int NtSetInformationFile(HANDLE handle,IO_STATUS_BLOCK *io,void *data,DWORD bytes,int kind) {
  int h=index_of(handle);
  NEED(io && kind==FileRenameInformation && (held[h]&DELETE) && held[0] && held[1]);
  if(h==2 && fault("published")) NEED(held[3] && !(held[3]&DELETE));
  FILE_RENAME_INFORMATION *r=data;
  NEED(!r->ReplaceIfExists && bytes>=sizeof(*r)+r->FileNameLength);
  int target;
  // Links has been redirected after all handles opened. Absolute names
  // now land in the foreign Tank. The held directories are unchanged.
  if(fault("retarget") && !r->RootDirectory && wcschr(r->FileName,L'\\'))
    target=h==2 ? 9 : 8;
  else target=lookup(r->RootDirectory,r->FileName,r->FileNameLength);
  fprintf(stderr,"move %d %d\n",h,target);
  if(fault("occupied")) return -1;
  if(fault("pending-move")) return STATUS_PENDING;
  moved=handle;
  return 0;
}
