// App-specific local storage. The application chooses both components.
// Only paths below the user data root are created by the Windows host.
#if !defined(_WIN32) && !defined(__APPLE__)
#define _POSIX_C_SOURCE 200809L
#endif
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { NAME_CAP = 100, DATA_CAP = 4096 };

static int letter(uint8_t c) {
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
}

static int component(const uint8_t *s, size_t n) {
    if (!s || !n || n > NAME_CAP || !letter(s[0]) || s[n - 1] == '.') return 0;
    for (size_t i = 1; i < n; ++i)
        if (!letter(s[i]) && !(s[i] >= '0' && s[i] <= '9') &&
            s[i] != '-' && s[i] != '_' && (s[i] != '.' || s[i - 1] == '.')) return 0;
    return 1;
}

// Avoid Windows device names on every platform, including CON.sqlite.
// Requiring a database suffix also avoids sidecar names such as x.db-wal.
static int database_name(const char *name) {
    const char *ext = strrchr(name, '.');
    if (!ext || (strcmp(ext, ".db") && strcmp(ext, ".sqlite") && strcmp(ext, ".sqlite3"))) return 0;
    size_t stem = strcspn(name, ".");
    if (stem == 3 || stem == 4) {
        char key[4];
        for (int i = 0; i < 3; ++i) {
            char c = name[i];
            key[i] = (c >= 'a' && c <= 'z') ? (char)(c - 'a' + 'A') : c;
        }
        key[3] = 0;
        if (stem == 3 && (!strcmp(key, "CON") || !strcmp(key, "PRN") ||
                          !strcmp(key, "AUX") || !strcmp(key, "NUL"))) return 0;
        if (stem == 4 && name[3] >= '0' && name[3] <= '9' &&
            (!strcmp(key, "COM") || !strcmp(key, "LPT"))) return 0;
    }
    return 1;
}

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shlobj.h>

static int directory(const WCHAR *path) {
    if (!CreateDirectoryW(path, NULL) && GetLastError() != ERROR_ALREADY_EXISTS) return 0;
    DWORD a = GetFileAttributesW(path);
    return a != INVALID_FILE_ATTRIBUTES && (a & FILE_ATTRIBUTE_DIRECTORY) && !(a & FILE_ATTRIBUTE_REPARSE_POINT);
}

static uint64_t resolve(const char *app, const char *file, uint8_t *out, size_t cap) {
    PWSTR home = NULL;
    if (FAILED(SHGetKnownFolderPath(&FOLDERID_LocalAppData, 0, NULL, &home))) return 0;
    WCHAR path[DATA_CAP];
    int n = swprintf(path, DATA_CAP, L"%ls\\Dracula", home);
    CoTaskMemFree(home);
    if (n < 4 || n >= DATA_CAP - 2 * NAME_CAP - 16 || path[0] == L'\\' || !directory(path)) return 0;
    int count = swprintf(path + n, DATA_CAP - n, L"\\app-%hs", app);
    if (count <= 0 || !directory(path)) return 0;
    n += count;
    if (swprintf(path + n, DATA_CAP - n, L"\\%hs", file) <= 0) return 0;
    int len = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, path, -1, (char *)out, (int)cap, NULL, NULL);
    return len > 1 ? (uint64_t)len - 1 : 0;
}
#else
#include <errno.h>
#include <sys/stat.h>

static int directory(const char *path) {
    if (mkdir(path, 0700) && errno != EEXIST) return 0;
    struct stat info;
    return !lstat(path, &info) && S_ISDIR(info.st_mode);
}

// The user data root may reside on a user-configured mount or link.
// Require real directories for the two components Dracula manages.
static int data_root(char *path) {
    struct stat st;
    if (stat(path, &st) == 0) return S_ISDIR(st.st_mode);
    if (errno != ENOENT) return 0;
    char *slash = strrchr(path, '/');
    if (!slash || slash == path) return directory(path);
    *slash = 0;
    int ok = data_root(path);
    *slash = '/';
    return ok && directory(path);
}

static uint64_t resolve(const char *app, const char *file, uint8_t *out, size_t cap) {
    const char *home = getenv("HOME");
#ifdef __APPLE__
    const char *suffix = "/Library/Application Support";
#else
    const char *suffix = "/.local/share";
    const char *xdg = getenv("XDG_DATA_HOME");
    if (xdg && xdg[0] == '/') { home = xdg; suffix = ""; }
#endif
    if (!home || home[0] != '/') return 0;
    char path[DATA_CAP];
    int n = snprintf(path, DATA_CAP, "%s%s", home, suffix);
    if (n <= 0 || n >= DATA_CAP - 2 * NAME_CAP - 24 || !data_root(path)) return 0;
    n += snprintf(path + n, DATA_CAP - n, "/Dracula");
    if (!directory(path)) return 0;
    n += snprintf(path + n, DATA_CAP - n, "/app-%s", app);
    if (!directory(path)) return 0;
    n += snprintf(path + n, DATA_CAP - n, "/%s", file);
    if (n <= 0 || (size_t)n >= cap) return 0;
    memcpy(out, path, (size_t)n + 1);
    return (uint64_t)n;
}
#endif

uint64_t dracula_sqlite_path(const uint8_t *app, size_t a, const uint8_t *file, size_t f,
                             uint8_t *out, size_t cap) {
    if (!out || !cap || cap > DATA_CAP || !component(app, a) || !component(file, f)) return 0;
    char id[NAME_CAP + 1], name[NAME_CAP + 1];
    memcpy(id, app, a);
    id[a] = 0;
    memcpy(name, file, f);
    name[f] = 0;
    if (!database_name(name)) return 0;
    return resolve(id, name, out, cap);
}
