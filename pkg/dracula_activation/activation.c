/* Admission and bounded launch transport. No user callback runs on a background
   thread. All public entry points belong to the application's main thread. */
#ifndef _WIN32
#ifndef __APPLE__
#define _POSIX_C_SOURCE 200809L
#endif
#endif
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

enum { PRIMARY = 1, FORWARDED, INVALID, BUSY, LIMIT = 8192, SLOTS = 16 };
typedef struct { uint32_t size; uint8_t bytes[LIMIT]; } Frame;
typedef struct { uint32_t head, used; Frame frames[SLOTS]; } Queue;
static Queue local;
static Frame pending;
static int active;

static int put(Queue *q, const uint8_t *bytes, size_t size) {
    if (!size || size > LIMIT || q->used >= SLOTS || q->head >= SLOTS) return 0;
    Frame *f = &q->frames[(q->head + q->used) % SLOTS];
    memcpy(f->bytes, bytes, size);
    f->size = (uint32_t)size;
    q->used++;
    return 1;
}

static int take(Queue *q) {
    if (!q->used || q->used > SLOTS || q->head >= SLOTS) return 0;
    Frame *f = &q->frames[q->head];
    pending = *f;
    memset(f, 0, sizeof *f);
    q->head = (q->head + 1) % SLOTS;
    q->used--;
    if (pending.size > LIMIT) pending.size = 0;
    return pending.size != 0;
}

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <aclapi.h>
#include <sddl.h>

static HANDLE gate, mapping;
static Queue *shared;

static int owned(HANDLE obj, PSID sid) {
    PSECURITY_DESCRIPTOR desc = NULL;
    PSID owner = NULL;
    DWORD rc = GetSecurityInfo(obj, SE_KERNEL_OBJECT, OWNER_SECURITY_INFORMATION,
                               &owner, NULL, NULL, NULL, &desc);
    int same = rc == ERROR_SUCCESS && owner && EqualSid(owner, sid);
    if (desc) LocalFree(desc);
    return same;
}

static int enter(HANDLE guard, DWORD ms) {
    DWORD rc = WaitForSingleObject(guard, ms);
    return rc == WAIT_OBJECT_0 || rc == WAIT_ABANDONED;
}

/* All opens and closes of the mapping occur under a per-session mutex.
   Only the primary keeps a mapping handle between operations. Kernel object
   lifetime reclaims the slot on process death. Never trust an object opened
   under a predictable name until its owner has been verified. */
static int admit(const char *id, const uint8_t *bytes, size_t size) {
    HANDLE token = NULL;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token)) return 0;
    union { TOKEN_USER user; BYTE raw[sizeof(TOKEN_USER) + SECURITY_MAX_SID_SIZE]; } info;
    DWORD needed;
    int got = GetTokenInformation(token, TokenUser, &info, sizeof info, &needed);
    CloseHandle(token);
    if (!got) return 0;
    PSID user = info.user.User.Sid;
    char *sid = NULL;
    if (!ConvertSidToStringSidA(user, &sid)) return 0;
    char acl[512], name[512], guard[512];
    snprintf(acl, sizeof acl, "O:%sD:P(A;;GA;;;%s)", sid, sid);
    snprintf(name, sizeof name, "Local\\Dracula.Activation.%s.%s", sid, id);
    snprintf(guard, sizeof guard, "Local\\Dracula.Admission.%s.%s", sid, id);
    LocalFree(sid);
    SECURITY_ATTRIBUTES sa = {sizeof sa, NULL, FALSE};
    if (!ConvertStringSecurityDescriptorToSecurityDescriptorA(acl, SDDL_REVISION_1,
                                                              &sa.lpSecurityDescriptor, NULL)) return 0;
    int result = 0;
    HANDLE mutex = CreateMutexA(&sa, FALSE, guard);
    if (mutex && owned(mutex, user) && enter(mutex, 1000)) {
        HANDLE file = CreateFileMappingA(INVALID_HANDLE_VALUE, &sa, PAGE_READWRITE, 0, sizeof(Queue), name);
        int exists = GetLastError() == ERROR_ALREADY_EXISTS;
        if (file && owned(file, user)) {
            Queue *q = MapViewOfFile(file, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(Queue));
            if (q && !exists) {
                result = PRIMARY;
                shared = q;
                mapping = file;
                gate = mutex;
            } else if (q) {
                result = put(q, bytes, size) ? FORWARDED : BUSY;
                UnmapViewOfFile(q);
            }
        }
        if (result != PRIMARY && file) CloseHandle(file);
        ReleaseMutex(mutex);
    }
    if (mutex && result != PRIMARY) CloseHandle(mutex);
    LocalFree(sa.lpSecurityDescriptor);
    return result;
}

static void receive_one(void) {
    if (enter(gate, 0)) {
        take(shared);
        ReleaseMutex(gate);
    }
}

static void shutdown_channel(void) {
    int locked = enter(gate, 1000);
    UnmapViewOfFile(shared);
    CloseHandle(mapping);
    if (locked) ReleaseMutex(gate);
    CloseHandle(gate);
    gate = mapping = NULL;
    shared = NULL;
}
#else
#include <sys/socket.h>
#include <sys/un.h>
#include <sys/stat.h>
#include <sys/file.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
#include <time.h>

static int channel = -1;
static struct sockaddr_un endpoint;

/* A private directory protects both the name and delivery. Serialize socket
   creation and stale-name recovery so simultaneous launches cannot both win. */
static int admit(const char *id, const uint8_t *bytes, size_t size) {
    char dir[64], path[128];
    snprintf(dir, sizeof dir, "/tmp/dracula-%u", (unsigned)geteuid());
    if (mkdir(dir, 0700) < 0 && errno != EEXIST) return 0;
    struct stat st;
    if (lstat(dir, &st) || !S_ISDIR(st.st_mode) || st.st_uid != geteuid() || (st.st_mode & 0077)) return 0;
    snprintf(path, sizeof path, "%s/admission", dir);
    int lock = open(path, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (lock < 0) return 0;
    /* Allow concurrent launches to finish binding the endpoint. Never wait
       indefinitely for an unresponsive process, even for another app ID. */
    for (int attempt = 0; flock(lock, LOCK_EX | LOCK_NB) < 0; ++attempt) {
        if (errno != EWOULDBLOCK && errno != EINTR) { close(lock); return 0; }
        if (attempt >= 50) { close(lock); return BUSY; }
        const struct timespec pause = {0, 2000000};
        nanosleep(&pause, NULL);
    }
    int result = 0;
    int sock = socket(AF_UNIX, SOCK_DGRAM, 0);
    if (sock >= 0) {
        endpoint.sun_family = AF_UNIX;
#ifdef __APPLE__
        endpoint.sun_len = sizeof endpoint;
#endif
        int written = snprintf(endpoint.sun_path, sizeof endpoint.sun_path, "%s/%s", dir, id);
        int buf = LIMIT * SLOTS;
        setsockopt(sock, SOL_SOCKET, SO_RCVBUF, &buf, sizeof buf);
        buf = LIMIT * 2;
        setsockopt(sock, SOL_SOCKET, SO_SNDBUF, &buf, sizeof buf);
        if (written > 0 && (size_t)written < sizeof endpoint.sun_path &&
            !fcntl(sock, F_SETFD, FD_CLOEXEC) && !fcntl(sock, F_SETFL, O_NONBLOCK)) {
            const struct sockaddr *dest = (const struct sockaddr *)&endpoint;
            ssize_t n = sendto(sock, bytes, size, 0, dest, sizeof endpoint);
            if (n == (ssize_t)size) result = FORWARDED;
            else if (n < 0 && (errno == ENOENT || errno == ECONNREFUSED)) {
                if (errno == ECONNREFUSED) unlink(endpoint.sun_path);
                if (bind(sock, dest, sizeof endpoint) == 0) {
                    channel = sock;
                    result = PRIMARY;
                }
            } else if (n < 0 && (errno == EAGAIN || errno == ENOBUFS)) result = BUSY;
        }
        if (result != PRIMARY) close(sock);
    }
    close(lock);
    return result;
}

static void receive_one(void) {
    uint8_t buf[LIMIT + 1];
    ssize_t got = recv(channel, buf, sizeof buf, 0);
    if (got > 0 && got <= LIMIT) {
        memcpy(pending.bytes, buf, (size_t)got);
        pending.size = (uint32_t)got;
    }
}

static void shutdown_channel(void) {
    unlink(endpoint.sun_path);
    close(channel);
    channel = -1;
}
#endif

#ifdef __APPLE__
static void install_events(void);
static void remove_events(void);
#endif

uint32_t dracula_activation_start(const uint8_t *id, size_t len, const uint8_t *bytes, size_t size) {
    if (active) return BUSY;
    if (!len || len > 72 || !size || size > LIMIT) return INVALID;
    char name[73];
    for (size_t i = 0; i < len; ++i) {
        uint8_t c = id[i];
        if (c >= 'A' && c <= 'Z') c += 'a' - 'A';
        if (c == '.' || c == '-') {
            if (!i || i + 1 == len || id[i-1] == '.' || id[i-1] == '-') return INVALID;
        } else if (!(c >= 'a' && c <= 'z') && !(c >= '0' && c <= '9')) return INVALID;
        name[i] = (char)c;
    }
    name[len] = 0;
    if (!strchr(name, '.')) return INVALID;
    int result = admit(name, bytes, size);
    if (result == PRIMARY) {
        active = 1;
        put(&local, bytes, size);
#ifdef __APPLE__
        install_events();
#endif
    }
    return (uint32_t)result;
}

uint64_t dracula_activation_pending(void) {
    if (active && !pending.size && !take(&local)) receive_one();
    return pending.size;
}

uint64_t dracula_activation_read(uint8_t *bytes, size_t capacity) {
    size_t n = pending.size;
    if (n > LIMIT || n != capacity || !n) return 0;
    memcpy(bytes, pending.bytes, n);
    memset(&pending, 0, sizeof pending);
    return n;
}

void dracula_activation_stop(void) {
    if (!active) return;
    active = 0;
#ifdef __APPLE__
    remove_events();
#endif
    shutdown_channel();
    memset(&local, 0, sizeof local);
    memset(&pending, 0, sizeof pending);
}
