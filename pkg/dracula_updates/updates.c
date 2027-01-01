// Single desktop UI thread. Only run the companion shipped with the app.
// The helper owns networking, verification, replacement and recovery.
#if defined(__APPLE__)
#define _DARWIN_C_SOURCE
#endif
#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

// A signed offer can be almost as large as the complete 64 KiB feed.
#define MAX_FRAME (64u * 1024u)
static unsigned char pending[MAX_FRAME + 2];
enum update_operation { CHECK, INSTALL, INSPECT, AUTOMATIC, SKIP, REMIND, RESET };
static const char *const verbs[] = {"check", "install", "inspect", "auto", "skip", "remind", "reset"};
static size_t used;

#if defined(_WIN32) || defined(__APPLE__)
static bool challenge(const char *token) {
    if (!token || strlen(token) != 64) return false;
    return strspn(token, "0123456789abcdef") == 64;
}
#endif

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <wchar.h>

static HANDLE reader;
static bool active(void) { return reader != NULL; }
static void disconnect(void) {
    if (reader) CloseHandle(reader);
    reader = NULL;
}

static bool launch(const char *verb, const char *version, uint32_t delay) {
    wchar_t path[32768], command[128];
    DWORD n = GetModuleFileNameW(NULL, path, 32768);
    if (!n || n >= 32768) return false;
    wchar_t *leaf = wcsrchr(path, L'\\');
    const wchar_t helper[] = L"DraculaUpdater.exe";
    if (!leaf || (size_t)(leaf + 1 - path) + sizeof helper / sizeof *helper > 32768) return false;
    memcpy(leaf + 1, helper, sizeof helper);
    DWORD attrs = GetFileAttributesW(path);
    if (attrs == INVALID_FILE_ATTRIBUTES || (attrs & (FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_REPARSE_POINT))) return false;
    int length;
    if (delay || !strcmp(verb, "install")) {
        DWORD value = delay ? (DWORD)delay : GetCurrentProcessId();
        length = swprintf(command, 128, L"DraculaUpdater.exe %hs %hs %lu", verb, version, value);
    } else if (version[0]) {
        length = swprintf(command, 128, L"DraculaUpdater.exe %hs %hs", verb, version);
    } else {
        length = swprintf(command, 128, L"DraculaUpdater.exe %hs", verb);
    }
    if (length <= 0 || length >= 128) return false;

    // Restrict inheritance to the helper's stdout pipe and NUL. In particular
    // do not retain handles to the app, its parent shell or the user's files.
    SECURITY_ATTRIBUTES sa = { sizeof sa, NULL, TRUE };
    HANDLE input = NULL, output = NULL;
    if (!CreatePipe(&input, &output, &sa, 0)) return false;
    HANDLE sink = CreateFileW(L"NUL", GENERIC_READ | GENERIC_WRITE,
                              FILE_SHARE_READ | FILE_SHARE_WRITE, &sa, OPEN_EXISTING, 0, NULL);
    bool ok = false;
    if (sink != INVALID_HANDLE_VALUE && SetHandleInformation(input, HANDLE_FLAG_INHERIT, 0)) {
        STARTUPINFOEXW si = {0};
        si.StartupInfo.cb = sizeof si;
        si.StartupInfo.dwFlags = STARTF_USESTDHANDLES;
        si.StartupInfo.hStdInput = sink;
        si.StartupInfo.hStdOutput = output;
        si.StartupInfo.hStdError = sink;
        SIZE_T size = 0;
        InitializeProcThreadAttributeList(NULL, 1, 0, &size);
        si.lpAttributeList = malloc(size);
        if (si.lpAttributeList && InitializeProcThreadAttributeList(si.lpAttributeList, 1, 0, &size)) {
            HANDLE handles[] = { output, sink };
            PROCESS_INFORMATION pi = {0};
            if (UpdateProcThreadAttribute(si.lpAttributeList, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST,
                                          handles, sizeof handles, NULL, NULL) &&
                CreateProcessW(path, command, NULL, NULL, TRUE, EXTENDED_STARTUPINFO_PRESENT | CREATE_NO_WINDOW,
                               NULL, NULL, &si.StartupInfo, &pi)) {
                CloseHandle(pi.hThread);
                CloseHandle(pi.hProcess);
                reader = input;
                ok = true;
            }
            DeleteProcThreadAttributeList(si.lpAttributeList);
        }
        free(si.lpAttributeList);
    }
    if (sink != INVALID_HANDLE_VALUE) CloseHandle(sink);
    CloseHandle(output);
    if (!ok) CloseHandle(input);
    return ok;
}

static int read_available(unsigned char *bytes, size_t capacity) {
    DWORD available = 0, got = 0;
    if (!PeekNamedPipe(reader, NULL, 0, NULL, &available, NULL)) return -1;
    if (!available) return 0;
    if (available > capacity) available = (DWORD)capacity;
    return ReadFile(reader, bytes, available, &got, NULL) && got ? (int)got : -1;
}

bool dracula_updates_acknowledge(void) {
    char token[65], line[96];
    if (GetEnvironmentVariableA("DRACULA_UPDATE_HEALTH", token, sizeof token) != 64 || !challenge(token)) return false;
    SetEnvironmentVariableW(L"DRACULA_UPDATE_HEALTH", NULL);
    char id[24];
    DWORD n = GetEnvironmentVariableA("DRACULA_UPDATE_PIPE", id, sizeof id);
    SetEnvironmentVariableW(L"DRACULA_UPDATE_PIPE", NULL);
    if (!n || n >= sizeof id || strspn(id, "0123456789") != n) return false;
    HANDLE out = (HANDLE)(uintptr_t)strtoull(id, NULL, 10);
    DWORD flags = 0;
    if (!GetHandleInformation(out, &flags) || !(flags & HANDLE_FLAG_INHERIT) ||
        GetFileType(out) != FILE_TYPE_PIPE) return false;
    int len = snprintf(line, sizeof line, "dracula-ready %s\n", token);
    DWORD sent = 0;
    bool ok = WriteFile(out, line, (DWORD)len, &sent, NULL) && sent == (DWORD)len;
    CloseHandle(out);
    return ok;
}

#elif defined(__APPLE__)
#include <unistd.h>
#include <spawn.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <libproc.h>
#include <dispatch/dispatch.h>
#include <fcntl.h>
#include <errno.h>
#include <crt_externs.h>

static int reader = -1;
static bool active(void) { return reader >= 0; }
static void disconnect(void) {
    if (reader >= 0) close(reader);
    reader = -1;
}

static void reap(void *value) {
    pid_t child = (pid_t)(intptr_t)value;
    while (waitpid(child, NULL, 0) < 0 && errno == EINTR) {}
}

static bool launch(const char *verb, const char *version, uint32_t delay) {
    char path[PROC_PIDPATHINFO_MAXSIZE];
    if (proc_pidpath(getpid(), path, sizeof path) <= 0) return false;
    char *leaf = strrchr(path, '/');
    const char suffix[] = ".app/Contents/MacOS";
    const char helper[] = "/Helpers/DraculaUpdater";
    if (!leaf || (size_t)(leaf - path) < sizeof suffix - 1 ||
        memcmp(leaf - (sizeof suffix - 1), suffix, sizeof suffix - 1)) return false;
    leaf -= strlen("/MacOS");
    if ((size_t)(leaf - path) + sizeof helper > sizeof path) return false;
    memcpy(leaf, helper, sizeof helper);
    struct stat info;
    if (lstat(path, &info) || !S_ISREG(info.st_mode)) return false;

    int fds[2];
    if (pipe(fds)) return false;
    bool ok = false;
    posix_spawn_file_actions_t actions;
    posix_spawnattr_t attrs;
    if (fcntl(fds[0], F_SETFL, O_NONBLOCK) != -1 && fcntl(fds[0], F_SETFD, FD_CLOEXEC) != -1 &&
        fcntl(fds[1], F_SETFD, FD_CLOEXEC) != -1 && !posix_spawn_file_actions_init(&actions)) {
        if (!posix_spawnattr_init(&attrs)) {
            char value[24];
            snprintf(value, sizeof value, "%u", delay ? delay : (uint32_t)getpid());
            char *args[] = {path, (char *)verb, version[0] ? (char *)version : NULL,
                            (delay || !strcmp(verb, "install")) ? value : NULL, NULL};
            pid_t child;
            if (!posix_spawnattr_setflags(&attrs, POSIX_SPAWN_CLOEXEC_DEFAULT) &&
                !posix_spawn_file_actions_adddup2(&actions, fds[1], STDOUT_FILENO) &&
                !posix_spawn_file_actions_addopen(&actions, STDIN_FILENO, "/dev/null", O_RDONLY, 0) &&
                !posix_spawn_file_actions_addopen(&actions, STDERR_FILENO, "/dev/null", O_WRONLY, 0) &&
                !posix_spawn(&child, path, &actions, &attrs, args, *_NSGetEnviron())) {
                dispatch_async_f(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0),
                                 (void *)(intptr_t)child, reap);
                reader = fds[0];
                ok = true;
            }
            posix_spawnattr_destroy(&attrs);
        }
        posix_spawn_file_actions_destroy(&actions);
    }
    close(fds[1]);
    if (!ok) close(fds[0]);
    return ok;
}

static int read_available(unsigned char *bytes, size_t capacity) {
    ssize_t n = read(reader, bytes, capacity);
    if (n < 0 && (errno == EAGAIN || errno == EINTR)) return 0;
    return n > 0 ? (int)n : -1;
}

bool dracula_updates_acknowledge(void) {
    const char *token = getenv("DRACULA_UPDATE_HEALTH");
    if (!challenge(token)) return false;
    char line[96];
    int len = snprintf(line, sizeof line, "dracula-ready %s\n", token);
    unsetenv("DRACULA_UPDATE_HEALTH");
    const char *id = getenv("DRACULA_UPDATE_PIPE");
    if (!id || strcmp(id, "3")) return false;
    unsetenv("DRACULA_UPDATE_PIPE");
    const int fd = 3;
    struct stat info;
    if (fstat(fd, &info) || !S_ISFIFO(info.st_mode)) return false;
    if (fcntl(fd, F_SETNOSIGPIPE, 1) < 0) { close(fd); return false; }
    ssize_t sent;
    do { sent = write(fd, line, (size_t)len); } while (sent < 0 && errno == EINTR);
    close(fd);
    return sent == len;
}

#else
static bool active(void) { return false; }
static void disconnect(void) {}
static bool launch(const char *verb, const char *version, uint32_t delay) {
    (void)verb; (void)version; (void)delay; return false;
}
static int read_available(unsigned char *p, size_t n) { (void)p; (void)n; return -1; }
bool dracula_updates_acknowledge(void) { return false; }
#endif

bool dracula_updates_request(uint32_t operation, const uint8_t *version, size_t n, uint32_t delay) {
    if (active() || operation > RESET || n > 17 || (n && !version)) return false;
    bool required = operation == INSTALL || operation == SKIP || operation == REMIND;
    if (required != (n != 0) || (operation == REMIND) != (delay != 0) || delay > 2592000) return false;
    char value[18] = {0};
    // Validate again at the FFI boundary before constructing any process arguments.
    unsigned parts = 1, digits = 0, number = 0;
    for (size_t i = 0; i < n; ++i) {
        unsigned char ch = version[i];
        if (ch == '.') {
            if (!digits || ++parts > 3) return false;
            number = digits = 0;
        } else {
            if (ch < '0' || ch > '9' || (digits && !number) || ++digits > 5) return false;
            number = number * 10 + ch - '0';
            if (number > 65535) return false;
        }
        value[i] = (char)ch;
    }
    if (n && (!digits || parts != 3)) return false;
    used = 0;
    return launch(verbs[operation], value, delay);
}

bool dracula_updates_launch(const uint8_t *version, size_t n) {
    return dracula_updates_request(n ? INSTALL : CHECK, version, n, 0);
}

void dracula_updates_release(void) {
    disconnect();
    used = 0;
}

// Look ahead without consuming a complete message. Idle polls allocate nothing.
uint64_t dracula_updates_frame(void) {
    if (!active()) return 0;
    unsigned char *end = memchr(pending, '\n', used);
    if (!end) {
        int got = read_available(pending + used, sizeof pending - used);
        if (got < 0) goto failed;
        used += (size_t)got;
        end = memchr(pending, '\n', used);
        if (!end) {
            if (used == sizeof pending) goto failed;
            return 0;
        }
    }
    size_t frame = (size_t)(end - pending);
    size_t n = frame;
    if (n && pending[n - 1] == '\r') --n;
    if (!n || n > MAX_FRAME) goto failed;
    return n;
failed:
    dracula_updates_release();
    return MAX_FRAME + 1;
}

// Capacity + 1 signals malformed output or an unexpected helper exit.
uint64_t dracula_updates_receive(uint8_t *buffer, size_t capacity) {
    uint64_t n = dracula_updates_frame();
    if (!n) return 0;
    if (!buffer || n > capacity || n > MAX_FRAME) goto failed;
    size_t frame = (size_t)n + (pending[n] == '\r');
    memcpy(buffer, pending, (size_t)n);
    used -= frame + 1;
    memmove(pending, pending + frame + 1, used);
    return n;
failed:
    dracula_updates_release();
    return capacity + 1;
}
