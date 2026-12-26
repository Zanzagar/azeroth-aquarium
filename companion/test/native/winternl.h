// The native calls of the simulated disk in windows.h. A name is looked up in the folder whose handle the caller gives.
typedef struct { USHORT Length,MaximumLength; wchar_t *Buffer; } UNICODE_STRING;
typedef struct { HANDLE RootDirectory; UNICODE_STRING *ObjectName; DWORD Attributes; } OBJECT_ATTRIBUTES;
typedef struct { int Status; } IO_STATUS_BLOCK;
typedef struct { unsigned char ReplaceIfExists; HANDLE RootDirectory; DWORD FileNameLength; wchar_t FileName[1]; } FILE_RENAME_INFORMATION;
typedef FILE_RENAME_INFORMATION FILE_LINK_INFORMATION;
enum { FileRenameInformation=10, FileLinkInformation=11, FILE_NON_DIRECTORY_FILE=0x40,
       FILE_OPEN_REPARSE_POINT=0x200000, FILE_SYNCHRONOUS_IO_NONALERT=0x20 };
enum { DOUBLE_DENIED=(int)0xC0000022, DOUBLE_MISSING=(int)0xC0000034, DOUBLE_TAKEN=(int)0xC0000035, DOUBLE_SHARING=(int)0xC0000043,
       DOUBLE_FOLDER=(int)0xC00000BA };
static void InitializeObjectAttributes(OBJECT_ATTRIBUTES *attr,UNICODE_STRING *name,DWORD flags,HANDLE root,void *sd) {
  NEED(!sd);
  *attr=(OBJECT_ATTRIBUTES){root,name,flags};
}
static int entry_of(const wchar_t *leaf,DWORD bytes) {
  for(int i=0;i<NAMES;i++) if(bytes==wcslen(entries[i])*sizeof(wchar_t) && !memcmp(leaf,entries[i],bytes)) return i;
  NEED(FALSE);
  return -1;
}
static int NtOpenFile(HANDLE *out,DWORD access,OBJECT_ATTRIBUTES *attr,IO_STATUS_BLOCK *io,DWORD share,DWORD options) {
  NEED(io && !attr->Attributes && at(attr->RootDirectory)->file==FOLDER);
  NEED(options==(FILE_OPEN_REPARSE_POINT|FILE_SYNCHRONOUS_IO_NONALERT|FILE_NON_DIRECTORY_FILE) && (access&SYNCHRONIZE) && share==FILE_SHARE_READ);
  int name=entry_of(attr->ObjectName->Buffer,attr->ObjectName->Length);
  *out=(HANDLE)16; // after a refusal this is not a handle, so any use of it stops the test
  if(refused()) return DOUBLE_DENIED;
  int file=disk[name];
  if(file==NOTHING) return DOUBLE_MISSING;
  if(files[file].attributes&FILE_ATTRIBUTE_DIRECTORY) return DOUBLE_FOLDER;
  if(name==AT_EXE && word("foreign-app")) return DOUBLE_DENIED;
  if(name==AT_EXE && word("held-app")) return DOUBLE_SHARING;
  if((access&FILE_WRITE_DATA) && (files[file].attributes&FILE_ATTRIBUTE_READONLY)) return DOUBLE_DENIED;
  if((access&FILE_WRITE_DATA) && files[file].running) return DOUBLE_SHARING;
  if(name==AT_SCR && file==APP && (access&FILE_READ_DATA) && (word("unreadable") || (word("unstartable") && (access&FILE_EXECUTE)) || scan-->0)) return word("scanner") ? DOUBLE_SHARING : DOUBLE_DENIED;
  if(file==OLD && (word("old-refused") || (word("old-unstartable") && (access&FILE_EXECUTE)))) return DOUBLE_DENIED;
  if(file==OLD && word("old-shared")) return DOUBLE_SHARING;
  HANDLE h=open_record(file,name,access,share);
  if(!h) return DOUBLE_SHARING;
  *out=h;
  return 0;
}
static int NtSetInformationFile(HANDLE handle,IO_STATUS_BLOCK *io,void *data,DWORD bytes,int kind) {
  struct open_file *h=at(handle);
  FILE_RENAME_INFORMATION *r=data;
  // Never replacing, and with no folder named the new name lies in the file's own.
  NEED(io && !r->ReplaceIfExists && !r->RootDirectory && bytes>=sizeof(*r)+r->FileNameLength);
  int to=entry_of(r->FileName,r->FileNameLength);
  if(kind==FileRenameInformation) NEED((h->access&DELETE) && h->name>=0);
  else {
    NEED(kind==FileLinkInformation);
    // No rule in Microsoft's reference, which asks for no right here. The helper promises itself this one, as CreateHardLinkW
    // opens the file and as Microsoft's own advice of June 2025 on link creation has it.
    NEED(h->access&FILE_WRITE_ATTRIBUTES);
  }
  if(refused()) return DOUBLE_DENIED;
  if(disk[to]!=NOTHING) return DOUBLE_TAKEN;
  if(kind==FileLinkInformation && word("unlinkable")) return DOUBLE_DENIED;
  if(h->file==OLD && to==AT_SCR && away-->0) return DOUBLE_SHARING;
  if(kind==FileRenameInformation) {
    NEED(disk[h->name]==h->file);
    vacate(h->name);
    arrive(h->file,to,FALSE);
    h->name=to;
    h->settles=17000000002000000ull+ ++now16;
  } else {
    arrive(h->file,to,TRUE);
    files[h->file].links++;
    files[h->file].changed=17000000002000000ull+ ++now16;
  }
  return 0;
}
