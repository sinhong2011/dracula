// Operating-system handles used by the Blood updater.
// Only host operations involving handles, PIDs and private inherited pipes
// live here. Blood owns the feed, verification, extraction and transaction.
#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <tlhelp32.h>
#include <wintrust.h>
#include <softpub.h>
#include <wchar.h>

static wchar_t *convert(const uint8_t *s, size_t n) {
    if (!n || n > 32760 || memchr(s, 0, n)) return NULL;
    wchar_t *w = calloc(n+1, sizeof(wchar_t));
    if (w && !MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)s, (int)n, w, (int)n)) {
        free(w); return NULL;
    }
    return w;
}

static HANDLE watcher, guard;
bool dr_update_lock(const uint8_t *dir, size_t n, const uint8_t *id, size_t len) {
    (void)dir; (void)n;
    if (len > 96) return false;
    char name[128];
    snprintf(name, sizeof(name), "Local\\Dracula.%.*s", (int)len, id);
    guard = CreateMutexA(NULL, FALSE, name);
    return guard && GetLastError() != ERROR_ALREADY_EXISTS;
}

// A cleanup child can first run after its caller has already exited.
// The parent id in the child's process entry survives that race. Never
// accept a caller-supplied pid without matching this kernel record.
static bool parent_matches(uint32_t pid) {
    bool match=false;
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0);
    if (snapshot == INVALID_HANDLE_VALUE) return false;
    PROCESSENTRY32W e = {.dwSize=sizeof(e)};
    for (BOOL ok=Process32FirstW(snapshot,&e);ok;ok=Process32NextW(snapshot,&e)) {
        if (e.th32ProcessID != GetCurrentProcessId()) continue;
        match=(e.th32ParentProcessID == pid);
        break;
    }
    CloseHandle(snapshot);
    return match;
}

bool dr_update_await_cleanup(uint32_t pid) {
    if (!parent_matches(pid)) return false;
    HANDLE process=OpenProcess(SYNCHRONIZE,FALSE,pid);
    if (!process) return GetLastError()==ERROR_INVALID_PARAMETER;
    DWORD result=WaitForSingleObject(process,20000);
    CloseHandle(process);
    return result==WAIT_OBJECT_0;
}

bool dr_update_watch(uint32_t pid) {
    if (!parent_matches(pid)) return false;
    watcher=OpenProcess(SYNCHRONIZE,FALSE,pid);
    return watcher && WaitForSingleObject(watcher,0)==WAIT_TIMEOUT;
}

bool dr_update_wait(void) {
    return watcher && WaitForSingleObject(watcher,20000)==WAIT_OBJECT_0;
}

bool dr_update_verify(const uint8_t *s, size_t n) {
    wchar_t *path = convert(s, n);
    if (!path) return false;
    WINTRUST_FILE_INFO info = {.cbStruct=sizeof(info),.pcwszFilePath=path};
    WINTRUST_DATA data = {.cbStruct=sizeof(data),.dwUIChoice=WTD_UI_NONE,.dwUnionChoice=WTD_CHOICE_FILE,.pFile=&info};
    GUID action = WINTRUST_ACTION_GENERIC_VERIFY_V2;
    bool ok = WinVerifyTrust(NULL,&action,&data)==ERROR_SUCCESS;
    free(path);
    return ok;
}

bool dr_update_launch(const uint8_t *exe, size_t en, const uint8_t *dir, size_t dn,
                      const uint8_t *token, size_t tn, bool candidate) {
    if (tn != 64) return false;
    wchar_t *app=convert(exe,en), *folder=convert(dir,dn), *secret=convert(token,tn);
    SECURITY_ATTRIBUTES sa={sizeof(sa),NULL,TRUE};
    HANDLE reader=NULL, writer=NULL;
    bool ok=false, ready=false;
    STARTUPINFOEXW si={0};
    PROCESS_INFORMATION pi={0};
    SIZE_T bytes=0;
    if (!app || !folder || !secret || !CreatePipe(&reader,&writer,&sa,0)) goto done;
    if (!SetHandleInformation(reader,HANDLE_FLAG_INHERIT,0)) goto done;
    si.StartupInfo.cb=sizeof(si);
    InitializeProcThreadAttributeList(NULL,1,0,&bytes);
    si.lpAttributeList=malloc(bytes);
    if (!si.lpAttributeList || !InitializeProcThreadAttributeList(si.lpAttributeList,1,0,&bytes)) goto done;
    ready=true;
    if (!UpdateProcThreadAttribute(si.lpAttributeList,0,PROC_THREAD_ATTRIBUTE_HANDLE_LIST,&writer,sizeof(writer),NULL,NULL)) goto done;
    wchar_t id[32];
    swprintf(id,32,L"%llu",(unsigned long long)(uintptr_t)writer);
    if (!SetEnvironmentVariableW(L"DRACULA_UPDATE_HEALTH",secret) || !SetEnvironmentVariableW(L"DRACULA_UPDATE_PIPE",id)) goto done;
    wchar_t *cmd=calloc(en+4,sizeof(wchar_t));
    if (!cmd) goto done;
    swprintf(cmd,en+4,L"\"%ls\"",app);
    BOOL created=CreateProcessW(app,cmd,NULL,NULL,TRUE,EXTENDED_STARTUPINFO_PRESENT,NULL,folder,&si.StartupInfo,&pi);
    free(cmd);
    if (!created) goto done;
    CloseHandle(writer); writer=NULL;
    char expected[96], actual[96];
    int need=snprintf(expected,sizeof(expected),"dracula-ready %.*s\n",64,token);
    ULONGLONG end=GetTickCount64()+25000;
    while (GetTickCount64()<end) {
        DWORD available=0, got=0;
        if (!PeekNamedPipe(reader,NULL,0,NULL,&available,NULL)) break;
        if (available >= (DWORD)need) {
            ok=ReadFile(reader,actual,(DWORD)need,&got,NULL) && got==(DWORD)need && !memcmp(actual,expected,got);
            break;
        }
        if (WaitForSingleObject(pi.hProcess,25)!=WAIT_TIMEOUT) break;
    }
    if (!ok && candidate) { TerminateProcess(pi.hProcess,1); WaitForSingleObject(pi.hProcess,5000); }
    CloseHandle(pi.hThread); CloseHandle(pi.hProcess);
done:
    SetEnvironmentVariableW(L"DRACULA_UPDATE_HEALTH",NULL);
    SetEnvironmentVariableW(L"DRACULA_UPDATE_PIPE",NULL);
    if (ready) DeleteProcThreadAttributeList(si.lpAttributeList);
    free(si.lpAttributeList);
    if (reader) CloseHandle(reader);
    if (writer) CloseHandle(writer);
    free(secret); free(folder); free(app);
    return ok;
}

void dr_update_finish(const uint8_t *dir, size_t dn, const uint8_t *id, size_t in,
                      const uint8_t *app, size_t an, const uint8_t *version, size_t vn) {
    wchar_t *folder=convert(dir,dn), *identity=convert(id,in), *name=convert(app,an), *v=convert(version,vn);
    HKEY key=NULL;
    wchar_t sub[256], location[1024], title[256], enabled[4];
    DWORD a=sizeof(location), b=sizeof(title), c=sizeof(enabled);
    if (!folder || !identity || !name || !v || in>96) goto done;
    swprintf(sub,256,L"Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\%ls",identity);
    if (RegOpenKeyExW(HKEY_CURRENT_USER,sub,0,KEY_QUERY_VALUE|KEY_SET_VALUE|KEY_WOW64_32KEY,&key)) goto done;
    if (RegGetValueW(key,NULL,L"InstallLocation",RRF_RT_REG_SZ,NULL,location,&a) ||
        RegGetValueW(key,NULL,L"DraculaApp",RRF_RT_REG_SZ,NULL,title,&b) ||
        RegGetValueW(key,NULL,L"DraculaUpdater",RRF_RT_REG_SZ,NULL,enabled,&c)) goto done;
    if (!_wcsicmp(folder,location) && !wcscmp(name,title) && !wcscmp(enabled,L"1"))
        RegSetValueExW(key,L"DisplayVersion",0,REG_SZ,(const BYTE *)v,(DWORD)((wcslen(v)+1)*sizeof(*v)));
done:
    if (key) RegCloseKey(key);
    free(folder);free(identity);free(name);free(v);
}

#else
#include <fcntl.h>
#include <poll.h>
#include <sys/file.h>
#include <signal.h>
#include <sys/wait.h>
#include <unistd.h>
#include <spawn.h>
#include <errno.h>
extern char **environ;
static int guard;
static pid_t parent;

bool dr_update_lock(const uint8_t *dir, size_t n, const uint8_t *id, size_t len) {
    (void)id; (void)len;
    char *path=strndup((const char *)dir,n);
    if (!path) return false;
    guard=open(path,O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);
    free(path);
    return guard >= 0 && flock(guard,LOCK_EX|LOCK_NB)==0;
}
bool dr_update_await_cleanup(uint32_t pid) { (void)pid; return false; }
bool dr_update_watch(uint32_t pid) { parent=getppid(); return parent > 1 && parent==(pid_t)pid; }
bool dr_update_wait(void) {
    for (int i=0;i<400 && getppid()==parent;i++) usleep(50000);
    return getppid()!=parent;
}
bool dr_update_verify(const uint8_t *s,size_t n) { (void)s; (void)n; return false; }
void dr_update_finish(const uint8_t *dir, size_t dn, const uint8_t *id, size_t in,
                      const uint8_t *app, size_t an, const uint8_t *version, size_t vn) {
    (void)dir; (void)dn; (void)id; (void)in; (void)app; (void)an; (void)version; (void)vn;
}

bool dr_update_launch(const uint8_t *exe, size_t en, const uint8_t *dir, size_t dn,
                      const uint8_t *token, size_t tn, bool candidate) {
#ifdef __APPLE__
    if (tn != 64) return false;
    char *app=strndup((const char *)exe,en), *folder=strndup((const char *)dir,dn);
    char secret[65], expected[96], actual[96];
    memcpy(secret,token,64); secret[64]=0;
    bool ok=false, init=false;
    int fds[2]={-1,-1};
    pid_t pid=0;
    posix_spawn_file_actions_t actions;
    if (!app || !folder || pipe(fds) || posix_spawn_file_actions_init(&actions)) goto done;
    init=true;
    if (posix_spawn_file_actions_addclose(&actions,fds[0]) ||
        posix_spawn_file_actions_adddup2(&actions,fds[1],3) ||
        (fds[1]!=3 && posix_spawn_file_actions_addclose(&actions,fds[1])) ||
        posix_spawn_file_actions_addchdir_np(&actions,folder) ||
        posix_spawn_file_actions_addopen(&actions,0,"/dev/null",O_RDONLY,0) ||
        posix_spawn_file_actions_addopen(&actions,1,"/dev/null",O_WRONLY,0) ||
        posix_spawn_file_actions_addopen(&actions,2,"/dev/null",O_WRONLY,0)) goto done;
    if (setenv("DRACULA_UPDATE_HEALTH",secret,1) || setenv("DRACULA_UPDATE_PIPE","3",1)) goto done;
    char *argv[]={app,NULL};
    if (posix_spawn(&pid,app,&actions,NULL,argv,environ)) goto done;
    close(fds[1]);fds[1]=-1;
    int need=snprintf(expected,sizeof(expected),"dracula-ready %s\n",secret);
    struct pollfd pollfd={fds[0],POLLIN,0};
    if (poll(&pollfd,1,25000)>0 && read(fds[0],actual,need)==need && !memcmp(actual,expected,need)) ok=true;
    if (!ok && candidate) { kill(pid,SIGKILL); while(waitpid(pid,NULL,0)<0 && errno==EINTR){} }
done:
    unsetenv("DRACULA_UPDATE_HEALTH");unsetenv("DRACULA_UPDATE_PIPE");
    if (init) posix_spawn_file_actions_destroy(&actions);
    if (fds[0]>=0) close(fds[0]);
    if (fds[1]>=0) close(fds[1]);
    free(app);free(folder);
    return ok;
#else
    return false;
#endif
}
#endif
