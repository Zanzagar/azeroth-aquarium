// Screensaver placement only. Requires 64-bit Windows and the host's Node-API.
// MinGW gates FileDispositionInfoEx on this Windows 10 RS1 value.
#define _WIN32_WINNT 0x0A000002
#define NAPI_VERSION 8
#include <windows.h>
#include <winternl.h>
#include <stdint.h>
#include <wchar.h>
#include <node_api.h>
#include "placement.h"

// Electron can run under both its viewer and screensaver filenames. Resolve the
// fixed Node-API symbols in this process's host executable, independent of its name.
#define API_NAMES(X) X(napi_get_cb_info) X(napi_get_value_string_utf16) X(napi_get_value_bigint_uint64) \
                     X(napi_create_string_utf8) X(napi_create_function)
#define POINTER(fn) __typeof__(&fn) fn;
struct Api { API_NAMES(POINTER) };
static int resolve(struct Api *api) {
  HMODULE host=GetModuleHandleW(NULL);
  if(!host) return 0;
#define BIND(fn) do { union { FARPROC raw; __typeof__(&fn) typed; } sym; \
  sym.raw=GetProcAddress(host,#fn); if(!sym.raw) return 0; api->fn=sym.typed; } while(0);
  API_NAMES(BIND)
  return 1;
}

static int text_arg(struct Api *api,napi_env env,napi_value arg,wchar_t *text,size_t cap) {
  size_t n=0,copied=0;
  return api->napi_get_value_string_utf16(env,arg,NULL,0,&n)==napi_ok && n>0 && n<cap &&
    api->napi_get_value_string_utf16(env,arg,(char16_t *)text,cap,&copied)==napi_ok &&
    copied==n && wcslen(text)==n;
}
// place(verb, scr, ...marks) -> what became of the disk, in one word. Arguments it cannot use change nothing.
static napi_value call(napi_env env,napi_callback_info info) {
  static const char *const words[]={"unchanged","unsupported","busy","denied","done","kept","restored","backup"};
  struct Api api;
  if(!resolve(&api)) return NULL;
  napi_value argv[ALL_MARKS+2],result;
  size_t count=ALL_MARKS+2;
  wchar_t verb[8],scr[PATH_CAP];
  uint64_t marks[ALL_MARKS];
  int task=0;
  enum outcome done=UNCHANGED;
  if(api.napi_get_cb_info(env,info,&count,argv,NULL,NULL)!=napi_ok || count<2 || !text_arg(&api,env,argv[0],verb,8)) goto finish;
  while(task<TASKS && wcscmp(verb,tasks[task].verb)) task++;
  // Node counts every argument given, also those beyond the room for them.
  if(task==TASKS || count!=tasks[task].marks+2) goto finish;
  if(!text_arg(&api,env,argv[1],scr,PATH_CAP)) { done=UNSUPPORTED; goto finish; } // most likely too long
  for(size_t i=0;i+2<count;i++){
    bool exact=false;
    if(api.napi_get_value_bigint_uint64(env,argv[i+2],&marks[i],&exact)!=napi_ok || !exact) goto finish;
  }
  done=place((enum task)task,scr,marks);
finish:
  if(api.napi_create_string_utf8(env,words[done],NAPI_AUTO_LENGTH,&result)!=napi_ok) return NULL;
  return result;
}
NAPI_MODULE_INIT() {
  struct Api api;
  napi_value fn;
  if(!resolve(&api)) return exports;
  if(api.napi_create_function(env,"place",NAPI_AUTO_LENGTH,call,NULL,&fn)!=napi_ok) return exports;
  return fn;
}
