// Native primitives for signed application extensions. The Blood host chooses
// the public key, file and store identifiers. No API here evaluates content.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { RECORD_LIMIT = 131072, PACKAGE_LIMIT = 49152, ID_LIMIT = 96, PATH_CAP = 4096 };

#if defined(_WIN32) || defined(__APPLE__)
static int nibble(uint8_t c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    return -1;
}

static int unhex(uint8_t *out, size_t bytes, const uint8_t *in, uint64_t n) {
    if (!in || n != 2 * bytes) return 0;
    for (size_t i = 0; i < bytes; ++i) {
        int hi = nibble(in[2 * i]), lo = nibble(in[2 * i + 1]);
        if (hi < 0 || lo < 0) return 0;
        out[i] = (uint8_t)((hi << 4) | lo);
    }
    return 1;
}

// A store name is one path component. Prefixes prevent collisions with
// reserved device names and with the lock and staging area.
static int valid_id(const uint8_t *s, uint64_t n) {
    if (!s || !n || n > ID_LIMIT) return 0;
    int dotted = 0, label = 0;
    for (uint64_t i = 0; i < n; ++i) {
        uint8_t c = s[i];
        if (c == '.') {
            if (!label || s[i - 1] == '-') return 0;
            dotted = 1;
            label = 0;
        } else {
            if (!(c >= 'a' && c <= 'z') && !(c >= '0' && c <= '9') && !(c == '-' && label)) return 0;
            if (++label > 63) return 0;
        }
    }
    return dotted && label && s[n - 1] != '-';
}
#endif

#ifdef _WIN32
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <bcrypt.h>
#include <shlobj.h>

static int verify(const uint8_t point[65], uint8_t sig[64], const uint8_t *text, size_t n) {
    struct {
        BCRYPT_ECCKEY_BLOB header;
        uint8_t xy[64];
    } blob = {{BCRYPT_ECDSA_PUBLIC_P256_MAGIC, 32}, {0}};
    memcpy(blob.xy, point + 1, sizeof blob.xy);
    BCRYPT_KEY_HANDLE key = NULL;
    uint8_t digest[32];
    if (!BCRYPT_SUCCESS(BCryptHash(BCRYPT_SHA256_ALG_HANDLE, NULL, 0, (PUCHAR)text, (ULONG)n,
                                   digest, sizeof digest))) return 0;
    if (!BCRYPT_SUCCESS(BCryptImportKeyPair(BCRYPT_ECDSA_P256_ALG_HANDLE, NULL, BCRYPT_ECCPUBLIC_BLOB,
                                             &key, (PUCHAR)&blob, sizeof blob, 0))) return 0;
    int ok = BCRYPT_SUCCESS(BCryptVerifySignature(key, NULL, digest, sizeof digest, sig, 64, 0));
    BCryptDestroyKey(key);
    return ok;
}

typedef struct { WCHAR path[PATH_CAP]; HANDLE lock; } Store;

// Check each parent as well as opening the file itself without following
// reparse points. Only ordinary drive paths may be supplied by the host.
static int local_path(WCHAR *path) {
    if (!((path[0] >= 'A' && path[0] <= 'Z') || (path[0] >= 'a' && path[0] <= 'z')) ||
        path[1] != ':' || path[2] != '\\' || !path[3] || wcschr(path + 2, ':')) return 0;
    for (WCHAR *p = path + 3; *p; ++p) {
        if (*p != '\\') continue;
        *p = 0;
        DWORD attr = GetFileAttributesW(path);
        *p = '\\';
        if (attr == INVALID_FILE_ATTRIBUTES || !(attr & FILE_ATTRIBUTE_DIRECTORY) ||
            (attr & FILE_ATTRIBUTE_REPARSE_POINT)) return 0;
    }
    return 1;
}

static uint64_t read_file(WCHAR *path, uint8_t *out, uint64_t cap) {
    if (!local_path(path)) return UINT64_MAX;
    HANDLE f = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE,
                           NULL, OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT, NULL);
    if (f == INVALID_HANDLE_VALUE) return GetLastError() == ERROR_FILE_NOT_FOUND ? 0 : UINT64_MAX;
    BY_HANDLE_FILE_INFORMATION info;
    DWORD got = 0;
    uint64_t size = UINT64_MAX;
    if (GetFileType(f) == FILE_TYPE_DISK && GetFileInformationByHandle(f, &info) &&
        !(info.dwFileAttributes & (FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_REPARSE_POINT)) &&
        info.nNumberOfLinks == 1 && !info.nFileSizeHigh && info.nFileSizeLow && info.nFileSizeLow <= cap &&
        ReadFile(f, out, info.nFileSizeLow, &got, NULL) && got == info.nFileSizeLow) size = got;
    CloseHandle(f);
    return size;
}

static uint64_t read_package(const uint8_t *path, size_t len, uint8_t *out, uint64_t cap) {
    WCHAR input[PATH_CAP], absolute[PATH_CAP];
    int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)path, (int)len, input, PATH_CAP - 1);
    if (n <= 0) return 0;
    input[n] = 0;
    for (int i = 0; i < n; ++i) {
        if (input[i] == '/') input[i] = '\\';
        if (input[i] == ':' && (i != 1 || input[2] != '\\')) return 0;
    }
    if ((input[0] == '\\' && input[1] == '\\') || input[n - 1] == '\\') return 0;
    DWORD count = GetFullPathNameW(input, PATH_CAP, absolute, NULL);
    if (!count || count >= PATH_CAP) return 0;
    return read_file(absolute, out, cap);
}

// 1 opened, 0 absent on read, -1 error. A writer holds the per-host lock
// across both checking the existing record and replacing it.
static int open_store(Store *s, const char *host, const char *id, int writing) {
    PWSTR home = NULL;
    if (FAILED(SHGetKnownFolderPath(&FOLDERID_LocalAppData, 0, NULL, &home))) return -1;
    int len = swprintf(s->path, PATH_CAP, L"%ls", home);
    CoTaskMemFree(home);
    if (len < 0 || len >= PATH_CAP - 2 * ID_LIMIT - 96 || !local_path(s->path)) return -1;
    DWORD home_attr = GetFileAttributesW(s->path);
    if (home_attr == INVALID_FILE_ATTRIBUTES || !(home_attr & FILE_ATTRIBUTE_DIRECTORY) ||
        (home_attr & FILE_ATTRIBUTE_REPARSE_POINT)) return -1;
    WCHAR folder[ID_LIMIT + 8];
    swprintf(folder, ID_LIMIT + 8, L"host-%hs", host);
    const WCHAR *parts[] = { L"Dracula", L"Extensions", folder };
    for (unsigned i = 0; i < 3; ++i) {
        len += swprintf(s->path + len, PATH_CAP - len, L"\\%ls", parts[i]);
        if (writing && !CreateDirectoryW(s->path, NULL) && GetLastError() != ERROR_ALREADY_EXISTS) return -1;
        DWORD attr = GetFileAttributesW(s->path);
        if (attr == INVALID_FILE_ATTRIBUTES) return GetLastError() == ERROR_FILE_NOT_FOUND && !writing ? 0 : -1;
        if (!(attr & FILE_ATTRIBUTE_DIRECTORY) || (attr & FILE_ATTRIBUTE_REPARSE_POINT)) return -1;
    }
    s->lock = INVALID_HANDLE_VALUE;
    if (writing) {
        swprintf(s->path + len, PATH_CAP - len, L"\\.lock");
        s->lock = CreateFileW(s->path, GENERIC_WRITE, 0, NULL, OPEN_ALWAYS, FILE_FLAG_OPEN_REPARSE_POINT, NULL);
        if (s->lock == INVALID_HANDLE_VALUE) return -1;
    }
    swprintf(s->path + len, PATH_CAP - len, L"\\id-%hs", id);
    return 1;
}

static uint64_t read_store(Store *s, uint8_t *out, uint64_t cap) {
    return read_file(s->path, out, cap);
}

static int replace_store(Store *s, const uint8_t *data, size_t len) {
    WCHAR pending[PATH_CAP];
    unsigned nonce[2];
    if (!BCRYPT_SUCCESS(BCryptGenRandom(NULL, (PUCHAR)nonce, sizeof nonce, BCRYPT_USE_SYSTEM_PREFERRED_RNG))) return 0;
    int dirlen = (int)(wcsrchr(s->path, '\\') - s->path);
    if (swprintf(pending, PATH_CAP, L"%.*ls\\.tmp-%08x%08x", dirlen, s->path, nonce[0], nonce[1]) < 0) return 0;
    HANDLE f = CreateFileW(pending, GENERIC_WRITE, 0, NULL, CREATE_NEW, FILE_FLAG_OPEN_REPARSE_POINT, NULL);
    if (f == INVALID_HANDLE_VALUE) return 0;
    DWORD written = 0;
    int ok = WriteFile(f, data, (DWORD)len, &written, NULL) && written == len && FlushFileBuffers(f);
    CloseHandle(f);
    if (ok && MoveFileExW(pending, s->path, MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)) return 1;
    DeleteFileW(pending);
    return 0;
}

static void close_store(Store *s) {
    if (s->lock != INVALID_HANDLE_VALUE) CloseHandle(s->lock);
}

#elif defined(__APPLE__)
#include <CoreFoundation/CoreFoundation.h>
#include <Security/Security.h>
#include <CommonCrypto/CommonDigest.h>
#include <errno.h>
#include <fcntl.h>
#include <pwd.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>

static int verify(const uint8_t point[65], uint8_t sig[64], const uint8_t *text, size_t n) {
    const void *keys[] = { kSecAttrKeyType, kSecAttrKeyClass };
    const void *values[] = { kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClassPublic };
    CFDictionaryRef attrs = CFDictionaryCreate(NULL, keys, values, 2, &kCFTypeDictionaryKeyCallBacks,
                                                &kCFTypeDictionaryValueCallBacks);
    CFDataRef bytes = CFDataCreate(NULL, point, 65);
    SecKeyRef key = attrs && bytes ? SecKeyCreateWithData(bytes, attrs, NULL) : NULL;
    if (bytes) CFRelease(bytes);
    if (attrs) CFRelease(attrs);
    if (!key) return 0;
    // RFC 4754 and P1363 both encode P-256 signatures as two 32-byte integers.
    // Older macOS SDKs use the original name for the same digest verifier.
    uint8_t hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(text, (CC_LONG)n, hash);
    CFDataRef digest = CFDataCreate(NULL, hash, sizeof hash);
    CFDataRef signature = CFDataCreate(NULL, sig, 64);
    SecKeyAlgorithm algorithm = NULL;
#if __MAC_OS_X_VERSION_MAX_ALLOWED >= 140000
    if (__builtin_available(macOS 14.0, *)) algorithm = kSecKeyAlgorithmECDSASignatureDigestRFC4754SHA256;
#endif
#if __MAC_OS_X_VERSION_MIN_REQUIRED < 140000
    if (!algorithm) algorithm = kSecKeyAlgorithmECDSASignatureRFC4754;
#endif
    int ok = digest && signature && SecKeyVerifySignature(key, algorithm, digest, signature, NULL);
    if (signature) CFRelease(signature);
    if (digest) CFRelease(digest);
    CFRelease(key);
    return ok;
}

typedef struct { int dir; char name[ID_LIMIT + 4]; } Store;

static uint64_t read_file(int dir, const char *path, uint8_t *out, uint64_t cap) {
    int fd = openat(dir, path, O_RDONLY | O_CLOEXEC | O_NONBLOCK | O_NOFOLLOW_ANY);
    if (fd < 0) return errno == ENOENT ? 0 : UINT64_MAX;
    uint64_t n = UINT64_MAX;
    struct stat st;
    if (!fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_nlink == 1 &&
        st.st_size > 0 && (uint64_t)st.st_size <= cap) {
        uint8_t extra;
        if (read(fd, out, st.st_size) == st.st_size && read(fd, &extra, 1) == 0) n = st.st_size;
    }
    close(fd);
    return n;
}

static uint64_t read_package(const uint8_t *path, size_t len, uint8_t *out, uint64_t cap) {
    CFStringRef valid = CFStringCreateWithBytes(NULL, path, len, kCFStringEncodingUTF8, false);
    if (!valid) return 0;
    CFRelease(valid);
    char name[PATH_CAP];
    memcpy(name, path, len);
    name[len] = 0;
    return read_file(AT_FDCWD, name, out, cap);
}

static int open_store(Store *s, const char *host, const char *id, int writing) {
    char buf[16384], folder[ID_LIMIT + 6];
    struct passwd user, *found = NULL;
    if (getpwuid_r(geteuid(), &user, buf, sizeof buf, &found) || !found || user.pw_dir[0] != '/') return -1;
    int flags = O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW_ANY;
    int dir = open(user.pw_dir, flags);
    if (dir < 0) return -1;
    snprintf(folder, sizeof folder, "host-%s", host);
    const char *parts[] = {"Library", "Application Support", "Dracula", "Extensions", folder};
    for (unsigned i = 0; i < 5; ++i) {
        if (writing && mkdirat(dir, parts[i], 0700) && errno != EEXIST) { close(dir); return -1; }
        int next = openat(dir, parts[i], flags);
        int absent = next < 0 && errno == ENOENT;
        close(dir);
        if (next < 0) return absent && !writing ? 0 : -1;
        dir = next;
    }
    if (writing && flock(dir, LOCK_EX | LOCK_NB)) { close(dir); return -1; }
    s->dir = dir;
    snprintf(s->name, sizeof s->name, "id-%s", id);
    return 1;
}

static uint64_t read_store(Store *s, uint8_t *out, uint64_t cap) {
    return read_file(s->dir, s->name, out, cap);
}

static int replace_store(Store *s, const uint8_t *data, size_t len) {
    char pending[32];
    snprintf(pending, sizeof pending, ".tmp-%08x%08x", arc4random(), arc4random());
    int fd = openat(s->dir, pending, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW_ANY, 0600);
    if (fd < 0) return 0;
    int ok = write(fd, data, len) == (ssize_t)len && !fsync(fd);
    if (close(fd)) ok = 0;
    if (ok && !renameat(s->dir, pending, s->dir, s->name)) {
        fsync(s->dir);
        return 1;
    }
    unlinkat(s->dir, pending, 0);
    return 0;
}

static void close_store(Store *s) { close(s->dir); }
#endif

uint32_t dracula_web_ext_verify(const uint8_t *key, uint64_t klen, const uint8_t *signature, uint64_t slen,
                                const uint8_t *message, uint64_t mlen) {
#if defined(_WIN32) || defined(__APPLE__)
    uint8_t point[65], sig[64];
    return message && mlen && mlen <= PACKAGE_LIMIT && unhex(point, sizeof point, key, klen) && point[0] == 4 &&
           unhex(sig, sizeof sig, signature, slen) && verify(point, sig, message, mlen);
#else
    (void)key; (void)klen; (void)signature; (void)slen; (void)message; (void)mlen;
    return 0;
#endif
}

uint64_t dracula_web_ext_read(const uint8_t *path, uint64_t len, uint8_t *out, uint64_t cap) {
#if defined(_WIN32) || defined(__APPLE__)
    if (!path || !len || len >= PATH_CAP || memchr(path, 0, len) || !out || !cap) return 0;
    uint64_t n = read_package(path, len, out, cap < PACKAGE_LIMIT ? cap : PACKAGE_LIMIT);
    return n == UINT64_MAX ? 0 : n;
#else
    (void)path; (void)len; (void)out; (void)cap;
    return 0;
#endif
}

#if defined(_WIN32) || defined(__APPLE__)
static int begin(Store *s, const uint8_t *host, uint64_t hlen, const uint8_t *id, uint64_t ilen, int writing) {
    if (!valid_id(host, hlen) || !valid_id(id, ilen)) return -1;
    char app[ID_LIMIT + 1], extension[ID_LIMIT + 1];
    memcpy(app, host, hlen);
    app[hlen] = 0;
    memcpy(extension, id, ilen);
    extension[ilen] = 0;
    return open_store(s, app, extension, writing);
}
#endif

// An empty store is different from an unreadable or truncated record. Never
// let a read error reset the caller's persisted minimum build.
uint64_t dracula_web_ext_load(const uint8_t *host, uint64_t hlen, const uint8_t *id, uint64_t ilen,
                             uint8_t *out, uint64_t cap) {
#if defined(_WIN32) || defined(__APPLE__)
    if (!out || !cap) return UINT64_MAX;
    Store s;
    int status = begin(&s, host, hlen, id, ilen, 0);
    if (status <= 0) return status == 0 ? 0 : UINT64_MAX;
    uint64_t n = read_store(&s, out, cap < RECORD_LIMIT ? cap : RECORD_LIMIT);
    close_store(&s);
    return n;
#else
    (void)host; (void)hlen; (void)id; (void)ilen; (void)out; (void)cap;
    return UINT64_MAX;
#endif
}

uint32_t dracula_web_ext_save(const uint8_t *host, uint64_t hlen, const uint8_t *id, uint64_t ilen,
                             const uint8_t *expected, uint64_t elen, const uint8_t *data, uint64_t len) {
#if defined(_WIN32) || defined(__APPLE__)
    if ((!expected && elen) || elen > RECORD_LIMIT || !data || !len || len > RECORD_LIMIT) return 0;
    Store s;
    if (begin(&s, host, hlen, id, ilen, 1) != 1) return 0;
    uint8_t *old = malloc(RECORD_LIMIT);
    int ok = old && read_store(&s, old, RECORD_LIMIT) == elen && (!elen || !memcmp(old, expected, elen)) &&
             replace_store(&s, data, len);
    free(old);
    close_store(&s);
    return ok;
#else
    (void)host; (void)hlen; (void)id; (void)ilen; (void)expected; (void)elen; (void)data; (void)len;
    return 0;
#endif
}
