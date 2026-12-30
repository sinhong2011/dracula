// The application owns the database path and SQL. A Blood Database holds
// only a token for its calling thread, never a pointer into SQLite.
#if !defined(_WIN32) && !defined(__APPLE__)
#define _POSIX_C_SOURCE 200809L
#endif
#include <math.h>
#include <stdatomic.h>
#include <stdint.h>
#include <string.h>

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <winsqlite/winsqlite3.h>
#else
#include <errno.h>
#include <sqlite3.h>
#include <sys/stat.h>
#endif

enum {
    CONNECTIONS = 32, PATH_CAP = 4096, MAX_SQL = 65536,
    MAX_VALUE = 1024 * 1024, MAX_FIELDS = 128, MAX_TIMEOUT = 60000,
    PROGRESS_INTERVAL = 1000, MAX_INTERVALS = 10000
};

typedef struct {
    uint64_t token;
    sqlite3 *db;
    sqlite3_stmt *stmt;
    int transaction, internal;
    int state, remaining, previous_changes, ddl, intervals;
    unsigned char bound[MAX_FIELDS];
} Connection;

static _Thread_local Connection slots[CONNECTIONS];
static _Atomic uint64_t serial;

static Connection *lookup(uint64_t handle) {
    if (handle) {
        for (int i = 0; i < CONNECTIONS; ++i)
            if (slots[i].token == handle) return &slots[i];
    }
    return NULL;
}

static uint32_t result(int code) { return (uint32_t)code & 255u; }

#ifdef _WIN32
// GetFullPathNameW can return a regular path for a DOS device with a
// suffix (for example NUL.db). Check the stem before asking the VFS.
static int device(const WCHAR *file) {
    size_t n = wcscspn(file, L".");
    while (n && file[n - 1] == L' ') --n;
    static const WCHAR *const names[] = {L"CON", L"NUL", L"AUX", L"PRN", L"CONIN$", L"CONOUT$"};
    for (size_t i = 0; i < sizeof names / sizeof names[0]; ++i)
        if (n == wcslen(names[i]) && !_wcsnicmp(file, names[i], n)) return 1;
    return n == 4 && (!_wcsnicmp(file, L"COM", 3) || !_wcsnicmp(file, L"LPT", 3)) &&
           wcschr(L"0123456789\u00b9\u00b2\u00b3", file[3]) != NULL;
}
#endif

// Parent directories must be trusted and stable. Reject a final link and
// special files. The host alone can request a private in-memory database.
static int local_path(const char *path) {
    if (sqlite3_strnicmp(path, "file:", 5) == 0) return 0;
#ifdef _WIN32
    WCHAR wide[PATH_CAP], full[PATH_CAP];
    if (!MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path, -1, wide, PATH_CAP)) return 0;
    WCHAR *leaf = NULL;
    DWORD n = GetFullPathNameW(wide, PATH_CAP, full, &leaf);
    if (n < 3 || n >= PATH_CAP || full[0] == L'\\' || !leaf || device(leaf) ||
        wcschr(full + 2, L':') || wcspbrk(full, L"*?")) return 0;
    DWORD attrs = GetFileAttributesW(full);
    if (attrs == INVALID_FILE_ATTRIBUTES) return GetLastError() == ERROR_FILE_NOT_FOUND;
    return !(attrs & (FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_REPARSE_POINT | FILE_ATTRIBUTE_DEVICE));
#else
    struct stat info;
    if (lstat(path, &info)) return errno == ENOENT;
    return S_ISREG(info.st_mode);
#endif
}

static int pragma_allowed(const char *name, const char *argument) {
    if (!name) return 0;
    // Only metadata queries and the application's schema version. Some
    // other pragmas can have side effects even during sqlite3_prepare_v2.
    static const char *const metadata[] = {
        "user_version", "table_info", "table_xinfo", "index_list", "index_info",
        "index_xinfo", "foreign_key_list", "foreign_key_check", "integrity_check", "quick_check"
    };
    for (size_t i = 0; i < sizeof metadata / sizeof metadata[0]; ++i)
        if (!sqlite3_stricmp(name, metadata[i])) return 1;
    return !argument && (!sqlite3_stricmp(name, "foreign_keys") ||
                         !sqlite3_stricmp(name, "schema_version") ||
                         !sqlite3_stricmp(name, "busy_timeout") ||
                         !sqlite3_stricmp(name, "journal_mode"));
}

static int authorize(void *data, int action, const char *a, const char *b,
                     const char *schema, const char *trigger) {
    (void)schema;
    (void)trigger;
    Connection *c = data;
    switch (action) {
        case SQLITE_TRANSACTION: return c->internal ? SQLITE_OK : SQLITE_DENY;
        case SQLITE_SAVEPOINT:
        case SQLITE_ATTACH:
        case SQLITE_DETACH: return SQLITE_DENY;
        case SQLITE_FUNCTION:
            return b && !sqlite3_stricmp(b, "load_extension") ? SQLITE_DENY : SQLITE_OK;
        case SQLITE_PRAGMA: return pragma_allowed(a, b) ? SQLITE_OK : SQLITE_DENY;
        // DROP can cascade deletes. Other DDL can also modify internal
        // records. Those do not belong in the direct change count.
        case SQLITE_CREATE_INDEX: case SQLITE_CREATE_TABLE: case SQLITE_CREATE_TRIGGER:
        case SQLITE_CREATE_VIEW: case SQLITE_CREATE_VTABLE: case SQLITE_CREATE_TEMP_INDEX:
        case SQLITE_CREATE_TEMP_TABLE: case SQLITE_CREATE_TEMP_TRIGGER: case SQLITE_CREATE_TEMP_VIEW:
        case SQLITE_DROP_INDEX: case SQLITE_DROP_TABLE: case SQLITE_DROP_TRIGGER:
        case SQLITE_DROP_VIEW: case SQLITE_DROP_VTABLE: case SQLITE_DROP_TEMP_INDEX:
        case SQLITE_DROP_TEMP_TABLE: case SQLITE_DROP_TEMP_TRIGGER: case SQLITE_DROP_TEMP_VIEW:
        case SQLITE_ALTER_TABLE: case SQLITE_ANALYZE: case SQLITE_REINDEX:
            c->ddl = 1;
            return SQLITE_OK;
        default: return SQLITE_OK;
    }
}

uint32_t dracula_sqlite_open(const uint8_t *path, size_t n, uint32_t readonly, uint32_t timeout,
                             uint64_t *handle, size_t count) {
    if (!handle || count != 1 || readonly > 1 || timeout > MAX_TIMEOUT) return SQLITE_MISUSE;
    *handle = 0;
    if (!path || !n || n >= PATH_CAP || memchr(path, 0, n)) return SQLITE_CANTOPEN;
    char name[PATH_CAP];
    memcpy(name, path, n);
    name[n] = 0;
    if (strcmp(name, ":memory:") == 0 ? readonly != 0 : !local_path(name)) return SQLITE_CANTOPEN;

    Connection *c = NULL;
    for (int i = 0; i < CONNECTIONS; ++i) {
        if (!slots[i].token) { c = &slots[i]; break; }
    }
    if (!c) return SQLITE_FULL;
    int flags = readonly ? SQLITE_OPEN_READONLY : SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE;
    sqlite3 *db = NULL;
    int rc = sqlite3_open_v2(name, &db, flags | SQLITE_OPEN_PRIVATECACHE, NULL);
    if (rc == SQLITE_OK && sqlite3_db_readonly(db, "main") != (int)readonly) rc = SQLITE_READONLY;
    if (rc == SQLITE_OK) rc = sqlite3_busy_timeout(db, (int)timeout);
    if (rc == SQLITE_OK) rc = sqlite3_db_config(db, SQLITE_DBCONFIG_ENABLE_FKEY, 1, NULL);
    if (rc == SQLITE_OK) rc = sqlite3_set_authorizer(db, authorize, c);
    if (rc != SQLITE_OK) {
        sqlite3_close(db);
        return result(rc);
    }

#ifdef SQLITE_DBCONFIG_DEFENSIVE
    sqlite3_db_config(db, SQLITE_DBCONFIG_DEFENSIVE, 1, NULL);
#endif
#ifdef SQLITE_DBCONFIG_TRUSTED_SCHEMA
    sqlite3_db_config(db, SQLITE_DBCONFIG_TRUSTED_SCHEMA, 0, NULL);
#endif
    sqlite3_limit(db, SQLITE_LIMIT_LENGTH, MAX_VALUE);
    sqlite3_limit(db, SQLITE_LIMIT_SQL_LENGTH, MAX_SQL);
    sqlite3_limit(db, SQLITE_LIMIT_COLUMN, MAX_FIELDS);
    sqlite3_limit(db, SQLITE_LIMIT_VARIABLE_NUMBER, MAX_FIELDS);
    sqlite3_limit(db, SQLITE_LIMIT_ATTACHED, 0);
    c->db = db;
    do {
        c->token = atomic_fetch_add_explicit(&serial, 1, memory_order_relaxed) + 1;
    } while (!c->token);
    *handle = c->token;
    return SQLITE_OK;
}

uint32_t dracula_sqlite_close(uint64_t handle) {
    Connection *c = lookup(handle);
    if (!c) return SQLITE_MISUSE;
    sqlite3_progress_handler(c->db, 0, NULL, NULL);
    sqlite3_finalize(c->stmt);
    int rc = sqlite3_close_v2(c->db); // SQLite rolls back any open transaction.
    *c = (Connection){0};
    return result(rc);
}

uint32_t dracula_sqlite_transaction(uint64_t handle, uint32_t op) {
    Connection *c = lookup(handle);
    if (!c || c->stmt || op < 1 || op > 4) return SQLITE_MISUSE;
    int begin = op == 1 || op == 4;
    if (begin == c->transaction) return SQLITE_MISUSE;
    // A constraint or I/O error can roll back SQLite itself. Refuse to
    // continue or commit that batch until Blood acknowledges the rollback.
    if (!begin && sqlite3_get_autocommit(c->db)) {
        if (op != 3) return SQLITE_ABORT;
        c->transaction = 0;
        return SQLITE_OK;
    }
    static const char *const sql[] = {NULL, "BEGIN IMMEDIATE", "COMMIT", "ROLLBACK", "BEGIN DEFERRED"};
    c->internal = 1;
    int rc = sqlite3_exec(c->db, sql[op], NULL, NULL, NULL);
    c->internal = 0;
    if (rc == SQLITE_OK) c->transaction = begin;
    return result(rc);
}

static int exhausted(void *data) {
    Connection *c = data;
    return ++c->intervals >= MAX_INTERVALS;
}

uint32_t dracula_sqlite_prepare(uint64_t handle, const uint8_t *sql, size_t n, uint32_t params) {
    Connection *c = lookup(handle);
    if (!c || c->stmt) return SQLITE_MISUSE;
    if (c->transaction && sqlite3_get_autocommit(c->db)) return SQLITE_ABORT;
    if (n > MAX_SQL) return SQLITE_TOOBIG;
    if (params > MAX_FIELDS) return SQLITE_RANGE;
    if (!sql || !n || memchr(sql, 0, n)) return SQLITE_ERROR;
    c->ddl = 0;
    c->intervals = 0;
    sqlite3_progress_handler(c->db, PROGRESS_INTERVAL, exhausted, c);
    const char *start = (const char *)sql, *tail = NULL;
    int rc = sqlite3_prepare_v2(c->db, start, (int)n, &c->stmt, &tail);
    if (rc == SQLITE_OK && !c->stmt) rc = SQLITE_ERROR;
    if (rc == SQLITE_OK && tail < start + n) {
        // Have SQLite distinguish trailing whitespace and comments from
        // another actual statement. Never step either on a multi-statement input.
        sqlite3_stmt *extra = NULL;
        rc = sqlite3_prepare_v2(c->db, tail, (int)(start + n - tail), &extra, NULL);
        if (extra) { sqlite3_finalize(extra); rc = SQLITE_ERROR; }
    }
    if (rc == SQLITE_OK && sqlite3_bind_parameter_count(c->stmt) != (int)params) rc = SQLITE_RANGE;
    if (rc != SQLITE_OK) {
        sqlite3_finalize(c->stmt);
        c->stmt = NULL;
        sqlite3_progress_handler(c->db, 0, NULL, NULL);
        return result(rc);
    }
    c->state = SQLITE_OK;
    c->remaining = (int)params;
    memset(c->bound, 0, params);
    c->previous_changes = sqlite3_total_changes(c->db);
    return SQLITE_OK;
}

uint32_t dracula_sqlite_bind(uint64_t handle, uint32_t index, uint32_t kind, int64_t integer,
                             double real, const uint8_t *bytes, size_t n) {
    Connection *c = lookup(handle);
    if (!c || !c->stmt || c->state != SQLITE_OK || (!bytes && n)) return SQLITE_MISUSE;
    if (!index || index > (uint32_t)sqlite3_bind_parameter_count(c->stmt)) return SQLITE_RANGE;
    if (n > MAX_VALUE) return SQLITE_TOOBIG;
    if (!bytes) bytes = (const uint8_t *)""; // Empty text and blobs are not SQL NULL.
    int i = (int)index, rc;
    switch (kind) {
        case SQLITE_NULL: rc = sqlite3_bind_null(c->stmt, i); break;
        case SQLITE_INTEGER: rc = sqlite3_bind_int64(c->stmt, i, integer); break;
        case SQLITE_FLOAT:
            if (!isfinite(real)) return SQLITE_MISMATCH;
            rc = sqlite3_bind_double(c->stmt, i, real);
            break;
        case SQLITE_TEXT: rc = sqlite3_bind_text(c->stmt, i, (const char *)bytes, (int)n, SQLITE_TRANSIENT); break;
        case SQLITE_BLOB: rc = sqlite3_bind_blob(c->stmt, i, bytes, (int)n, SQLITE_TRANSIENT); break;
        default: return SQLITE_MISMATCH;
    }
    if (rc == SQLITE_OK && !c->bound[i - 1]) {
        c->bound[i - 1] = 1;
        --c->remaining;
    }
    return result(rc);
}

uint32_t dracula_sqlite_step(uint64_t handle) {
    Connection *c = lookup(handle);
    if (!c || !c->stmt || (c->state != SQLITE_OK && c->state != SQLITE_ROW)) return SQLITE_MISUSE;
    if (c->remaining) return SQLITE_RANGE;
    c->state = sqlite3_step(c->stmt);
    return result(c->state);
}

uint32_t dracula_sqlite_columns(uint64_t handle, uint64_t *count, size_t len) {
    Connection *c = lookup(handle);
    if (!c || !c->stmt || !count || len != 1) return SQLITE_MISUSE;
    *count = (uint64_t)sqlite3_column_count(c->stmt);
    return SQLITE_OK;
}

uint32_t dracula_sqlite_column(uint64_t handle, uint32_t index, uint32_t name,
                               uint64_t *info, size_t len, uint8_t *out, size_t cap) {
    Connection *c = lookup(handle);
    if (!c || !c->stmt || !info || len != 2 || name > 1 || (!out && cap)) return SQLITE_MISUSE;
    if (index >= (uint32_t)sqlite3_column_count(c->stmt)) return SQLITE_RANGE;
    if (!name && c->state != SQLITE_ROW) return SQLITE_MISUSE;

    int i = (int)index;
    info[0] = name ? SQLITE_TEXT : (uint64_t)sqlite3_column_type(c->stmt, i);
    info[1] = 0;
    const void *data;
    size_t n;
    switch (info[0]) {
        case SQLITE_NULL: return SQLITE_OK;
        case SQLITE_INTEGER:
            info[1] = (uint64_t)sqlite3_column_int64(c->stmt, i);
            return SQLITE_OK;
        case SQLITE_FLOAT: {
            double value = sqlite3_column_double(c->stmt, i);
            if (!isfinite(value)) return SQLITE_MISMATCH;
            memcpy(&info[1], &value, sizeof value);
            return SQLITE_OK;
        }
        case SQLITE_TEXT:
            if (name) {
                data = sqlite3_column_name(c->stmt, i);
                if (!data) return SQLITE_NOMEM;
                n = strlen(data);
                break;
            }
            data = sqlite3_column_text(c->stmt, i);
            if (!data) return SQLITE_NOMEM;
            n = (size_t)sqlite3_column_bytes(c->stmt, i);
            break;
        case SQLITE_BLOB:
            data = sqlite3_column_blob(c->stmt, i);
            if (!data && sqlite3_errcode(c->db) == SQLITE_NOMEM) return SQLITE_NOMEM;
            n = (size_t)sqlite3_column_bytes(c->stmt, i);
            break;
        default: return SQLITE_MISMATCH;
    }
    if (n > MAX_VALUE) return SQLITE_TOOBIG;
    info[1] = n;
    if (n && n <= cap) memcpy(out, data, n);
    return SQLITE_OK;
}

uint32_t dracula_sqlite_finish(uint64_t handle, int64_t *change, size_t len) {
    Connection *c = lookup(handle);
    if (!c || !c->stmt || !change || len != 2) return SQLITE_MISUSE;
    int rc = sqlite3_finalize(c->stmt);
    c->stmt = NULL;
    sqlite3_progress_handler(c->db, 0, NULL, NULL);
    // sqlite3_changes() alone keeps the previous DML count after SELECT or DDL.
    change[0] = rc == SQLITE_OK && c->state == SQLITE_DONE && !c->ddl &&
                c->previous_changes != sqlite3_total_changes(c->db) ? sqlite3_changes(c->db) : 0;
    change[1] = sqlite3_last_insert_rowid(c->db);
    return result(rc);
}
