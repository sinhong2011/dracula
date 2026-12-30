// Single metadata sample. No wait for changes, retained file handle or
// callback into Blood. Word layout is private to this host and process.
#if !defined(_WIN32) && !defined(__APPLE__)
#define _POSIX_C_SOURCE 200809L
#endif
#include <stdint.h>
#include <string.h>

enum { MISSING = 0, PRESENT = 1, FAILED = 2, WORDS = 8, PATH_CAP = 4096 };

#ifdef _WIN32
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0602
#endif
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

static int separator(uint8_t c) { return c == '/' || c == '\\'; }

static uint32_t inspect(const uint8_t *path, size_t n, uint64_t *words) {
    // Reject UNC/device namespaces and alternate data streams. The local
    // application selects a normal file, never an arbitrary named pipe.
    if (separator(path[n - 1]) || (n >= 2 && separator(path[0]) && separator(path[1]))) return FAILED;
    for (size_t i = 0; i < n; ++i) {
        if (path[i] == ':' && i != 1) return FAILED;
    }
    WCHAR wide[PATH_CAP];
    int len = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)path,
                                  (int)n, wide, PATH_CAP - 1);
    if (!len) return FAILED;
    wide[len] = 0;
    HANDLE file = CreateFileW(wide, FILE_READ_ATTRIBUTES,
                              FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                              NULL, OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT, NULL);
    if (file == INVALID_HANDLE_VALUE) {
        DWORD error = GetLastError();
        return error == ERROR_FILE_NOT_FOUND || error == ERROR_PATH_NOT_FOUND ? MISSING : FAILED;
    }
    BY_HANDLE_FILE_INFORMATION info;
    uint32_t status = FAILED;
    if (GetFileType(file) == FILE_TYPE_DISK && GetFileInformationByHandle(file, &info) &&
        !(info.dwFileAttributes & (FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_REPARSE_POINT))) {
        FILE_ID_INFO identity;
        if (GetFileInformationByHandleEx(file, FileIdInfo, &identity, sizeof identity)) {
            words[0] = identity.VolumeSerialNumber;
            memcpy(words + 1, &identity.FileId, sizeof identity.FileId);
        } else {
            words[0] = info.dwVolumeSerialNumber;
            words[1] = ((uint64_t)info.nFileIndexHigh << 32) | info.nFileIndexLow;
            words[2] = 0;
        }
        words[3] = ((uint64_t)info.nFileSizeHigh << 32) | info.nFileSizeLow;
        words[4] = ((uint64_t)info.ftLastWriteTime.dwHighDateTime << 32) | info.ftLastWriteTime.dwLowDateTime;
        words[5] = ((uint64_t)info.ftCreationTime.dwHighDateTime << 32) | info.ftCreationTime.dwLowDateTime;
        FILE_BASIC_INFO basic;
        words[6] = GetFileInformationByHandleEx(file, FileBasicInfo, &basic, sizeof basic)
            ? (uint64_t)basic.ChangeTime.QuadPart : 0;
        words[7] = info.dwFileAttributes;
        status = PRESENT;
    }
    CloseHandle(file);
    return status;
}
#else
#include <errno.h>
#include <sys/stat.h>

static uint32_t inspect(const uint8_t *path, size_t n, uint64_t *words) {
    if (path[n - 1] == '/') return FAILED;
    char name[PATH_CAP];
    memcpy(name, path, n);
    name[n] = 0;
    struct stat entry;
    if (lstat(name, &entry)) return errno == ENOENT ? MISSING : FAILED;
    if (!S_ISREG(entry.st_mode)) return FAILED;
    words[0] = entry.st_dev;
    words[1] = entry.st_ino;
    words[2] = 0;
    words[3] = entry.st_size;
#ifdef __APPLE__
    words[4] = entry.st_mtimespec.tv_sec;
    words[5] = entry.st_mtimespec.tv_nsec;
    words[6] = entry.st_ctimespec.tv_sec;
    words[7] = entry.st_ctimespec.tv_nsec;
#else
    words[4] = entry.st_mtim.tv_sec;
    words[5] = entry.st_mtim.tv_nsec;
    words[6] = entry.st_ctim.tv_sec;
    words[7] = entry.st_ctim.tv_nsec;
#endif
    return PRESENT;
}
#endif

uint32_t dracula_watch_snapshot(const uint8_t *path, size_t n, uint64_t *words, size_t count) {
    if (count != WORDS || !n || n >= PATH_CAP || memchr(path, 0, n)) return FAILED;
    return inspect(path, n, words);
}
