// Run in a writable scratch directory. Use -std=c11 -Wall -Wextra -Werror
// and link with winsqlite3.lib on Windows, -lsqlite3 -pthread elsewhere.
#include "../pkg/dracula_sqlite/database.c"
#include <stdio.h>
#include <stdlib.h>
#ifndef _WIN32
#include <pthread.h>
#include <unistd.h>
#endif

#define CHECK(expr) do { \
    if (!(expr)) { \
        fprintf(stderr, "SQLite test failed at line %d: %s\n", __LINE__, #expr); \
        exit(EXIT_FAILURE); \
    } \
} while (0)
#define BYTES(s) (const uint8_t *)(s), sizeof(s) - 1

static uint64_t memory(void) {
    uint64_t h = 0;
    CHECK(dracula_sqlite_open(BYTES(":memory:"), 0, 0, &h, 1) == SQLITE_OK && h != 0);
    return h;
}

static int64_t run(uint64_t h, const char *sql) {
    int64_t change[2];
    CHECK(dracula_sqlite_prepare(h, (const uint8_t *)sql, strlen(sql), 0) == SQLITE_OK);
    uint32_t rc;
    do { rc = dracula_sqlite_step(h); } while (rc == SQLITE_ROW);
    CHECK(rc == SQLITE_DONE);
    CHECK(dracula_sqlite_finish(h, change, 2) == SQLITE_OK);
    return change[0];
}

static uint64_t scalar(uint64_t h, const char *sql) {
    int64_t change[2];
    uint64_t info[2];
    CHECK(dracula_sqlite_prepare(h, (const uint8_t *)sql, strlen(sql), 0) == SQLITE_OK);
    CHECK(dracula_sqlite_step(h) == SQLITE_ROW);
    CHECK(dracula_sqlite_column(h, 0, 0, info, 2, NULL, 0) == SQLITE_OK && info[0] == SQLITE_INTEGER);
    CHECK(dracula_sqlite_step(h) == SQLITE_DONE);
    CHECK(dracula_sqlite_finish(h, change, 2) == SQLITE_OK && change[0] == 0);
    return info[1];
}

static void values(void) {
    uint64_t h = memory(), count, info[2];
    int64_t change[2];
    uint8_t blob[] = {0, 0xff, 3, 4};
    uint8_t value[32] = {42};
    const char text[] = "a\0'\xe6\xb8\xac\xe8\xa9\xa6";
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT :n AS dup, ?2 AS dup, @t, $b, ?, ?, ?, :n"), 7) == 0);
    CHECK(dracula_sqlite_columns(h, &count, 1) == 0 && count == 8);
    for (uint32_t i = 0; i < 2; ++i) {
        CHECK(dracula_sqlite_column(h, i, 1, info, 2, value, 1) == 0 && value[0] == 42);
        CHECK(info[0] == SQLITE_TEXT && info[1] == 3);
        CHECK(dracula_sqlite_column(h, i, 1, info, 2, value, 3) == 0 && !memcmp(value, "dup", 3));
        value[0] = 42;
    }
    CHECK(dracula_sqlite_column(h, 0, 0, info, 2, NULL, 0) == SQLITE_MISUSE);
    CHECK(dracula_sqlite_column(h, 8, 1, info, 2, NULL, 0) == SQLITE_RANGE);
    CHECK(dracula_sqlite_bind(h, 1, SQLITE_INTEGER, INT64_MIN, 0, NULL, 0) == 0);
    CHECK(dracula_sqlite_bind(h, 2, SQLITE_FLOAT, 0, 1.25, NULL, 0) == 0);
    CHECK(dracula_sqlite_bind(h, 3, SQLITE_TEXT, 0, 0, BYTES(text)) == 0);
    CHECK(dracula_sqlite_bind(h, 4, SQLITE_BLOB, 0, 0, blob, sizeof blob) == 0);
    memset(blob, 77, sizeof blob);
    CHECK(dracula_sqlite_bind(h, 5, SQLITE_TEXT, 0, 0, NULL, 0) == 0);
    CHECK(dracula_sqlite_bind(h, 6, SQLITE_BLOB, 0, 0, NULL, 0) == 0);
    CHECK(dracula_sqlite_bind(h, 6, SQLITE_BLOB, 0, 0, NULL, 0) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_RANGE); // Parameter 7 is still missing.
    CHECK(dracula_sqlite_bind(h, 7, SQLITE_NULL, 0, 0, NULL, 0) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_ROW);
    CHECK(dracula_sqlite_bind(h, 1, SQLITE_NULL, 0, 0, NULL, 0) == SQLITE_MISUSE);
    CHECK(dracula_sqlite_column(h, 0, 0, info, 2, NULL, 0) == 0 && info[0] == SQLITE_INTEGER);
    CHECK(info[1] == (uint64_t)INT64_MIN);
    CHECK(dracula_sqlite_column(h, 1, 0, info, 2, NULL, 0) == 0 && info[0] == SQLITE_FLOAT);
    double real;
    memcpy(&real, &info[1], sizeof real);
    CHECK(real == 1.25);
    CHECK(dracula_sqlite_column(h, 2, 0, info, 2, value, sizeof value) == 0);
    CHECK(info[0] == SQLITE_TEXT && info[1] == sizeof text - 1 && !memcmp(value, BYTES(text)));
    CHECK(dracula_sqlite_column(h, 3, 0, info, 2, NULL, 0) == 0);
    CHECK(info[0] == SQLITE_BLOB && info[1] == 4);
    CHECK(dracula_sqlite_column(h, 3, 0, info, 2, value, sizeof value) == 0);
    CHECK(!memcmp(value, "\0\xff\3\4", 4));
    CHECK(dracula_sqlite_column(h, 4, 0, info, 2, NULL, 0) == 0 && info[0] == SQLITE_TEXT && info[1] == 0);
    CHECK(dracula_sqlite_column(h, 5, 0, info, 2, NULL, 0) == 0 && info[0] == SQLITE_BLOB && info[1] == 0);
    CHECK(dracula_sqlite_column(h, 6, 0, info, 2, NULL, 0) == 0 && info[0] == SQLITE_NULL);
    CHECK(dracula_sqlite_column(h, 7, 0, info, 2, NULL, 0) == 0 && info[1] == (uint64_t)INT64_MIN);
    CHECK(dracula_sqlite_step(h) == SQLITE_DONE);
    CHECK(dracula_sqlite_step(h) == SQLITE_MISUSE); // No automatic statement reset.
    CHECK(dracula_sqlite_finish(h, change, 2) == 0 && !change[0]);
    CHECK(dracula_sqlite_close(h) == 0);
}

static void policy(void) {
    uint64_t h = memory(), info[2];
    int64_t change[2];
    CHECK(run(h, "CREATE TABLE t(id INTEGER PRIMARY KEY, title TEXT)") == 0);
    const char *const rejected[] = {
        "", "  -- missing\n", ";;;", "BEGIN", "COMMIT", "END", "ROLLBACK", "SAVEPOINT ab",
        "ROLLBACK TO ab", "RELEASE ab", "ATTACH ':memory:' AS another", "DETACH main",
        "SELECT load_extension('example')", "PRAGMA foreign_keys=OFF", "PRAGMA writable_schema=1",
        "PRAGMA busy_timeout=123", "PRAGMA temp_store_directory='.'",
        "INSERT INTO t DEFAULT VALUES; SELECT 2",
        "INSERT INTO t DEFAULT VALUES; --comment\n; INSERT INTO t DEFAULT VALUES",
        "INSERT INTO t DEFAULT VALUES; /* more */ INVALID",
        "INSERT INTO t DEFAULT VALUES; PRAGMA foreign_keys=OFF", "SELECT ?129"
    };
    for (size_t i = 0; i < sizeof rejected / sizeof rejected[0]; ++i)
        CHECK(dracula_sqlite_prepare(h, (const uint8_t *)rejected[i], strlen(rejected[i]), 0) != 0);
    CHECK(dracula_sqlite_prepare(h, BYTES("INSERT INTO t DEFAULT VALUES\0; SELECT 2"), 0) != 0);
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT ?"), 0) == SQLITE_RANGE);
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT ?"), 2) == SQLITE_RANGE);
    CHECK(scalar(h, "SELECT count(*) FROM t") == 0);
    CHECK(scalar(h, "PRAGMA foreign_keys") == 1 && scalar(h, "PRAGMA busy_timeout") == 0);
    CHECK(run(h, "PRAGMA user_version=7") == 0 && scalar(h, "PRAGMA user_version") == 7);
    CHECK(run(h, "INSERT INTO t VALUES(7, 'a;b'); --ok\n /* ok */ ;") == 1);
    CHECK(dracula_sqlite_prepare(h, BYTES("INSERT INTO t(title) VALUES(?)"), 1) == 0);
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT 1"), 0) == SQLITE_MISUSE);
    CHECK(dracula_sqlite_transaction(h, 1) == SQLITE_MISUSE);
    CHECK(dracula_sqlite_bind(h, 0, SQLITE_NULL, 0, 0, NULL, 0) == SQLITE_RANGE);
    CHECK(dracula_sqlite_bind(h, 1, SQLITE_FLOAT, 0, INFINITY, NULL, 0) == SQLITE_MISMATCH);
    CHECK(dracula_sqlite_bind(h, 1, SQLITE_FLOAT, 0, NAN, NULL, 0) == SQLITE_MISMATCH);
    CHECK(dracula_sqlite_bind(h, 1, SQLITE_TEXT, 0, 0, BYTES("'); DROP TABLE t; --")) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_DONE);
    CHECK(dracula_sqlite_finish(h, change, 2) == 0 && change[0] == 1 && change[1] == 8);
    CHECK(scalar(h, "SELECT count(*) FROM t") == 2);
    CHECK(run(h, "CREATE TABLE audit(id INTEGER)") == 0);
    CHECK(run(h, "CREATE TRIGGER inserted AFTER INSERT ON t BEGIN INSERT INTO audit VALUES(new.id); END;") == 0);
    CHECK(run(h, "INSERT INTO t DEFAULT VALUES") == 1);
    CHECK(scalar(h, "SELECT count(*) FROM audit") == 1);
    CHECK(run(h, "UPDATE t SET title = 'no' WHERE id=999") == 0);
    CHECK(run(h, "CREATE TABLE dependent(id REFERENCES t(id) ON DELETE CASCADE)") == 0);
    CHECK(run(h, "INSERT INTO dependent VALUES(7)") == 1);
    CHECK(run(h, "DROP TABLE t") == 0 && scalar(h, "SELECT count(*) FROM dependent") == 0);
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT 1e999"), 0) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_ROW);
    CHECK(dracula_sqlite_column(h, 0, 0, info, 2, NULL, 0) == SQLITE_MISMATCH);
    CHECK(dracula_sqlite_finish(h, change, 2) == 0);
    CHECK(dracula_sqlite_close(h) == 0);
}

static void transactions(void) {
    uint64_t h = memory();
    int64_t change[2];
    run(h, "CREATE TABLE p(id INTEGER PRIMARY KEY)");
    run(h, "CREATE TABLE f(id REFERENCES p(id) DEFERRABLE INITIALLY DEFERRED)");
    CHECK(dracula_sqlite_transaction(h, 1) == 0);
    CHECK(dracula_sqlite_transaction(h, 1) == SQLITE_MISUSE);
    run(h, "INSERT INTO p VALUES(1)");
    run(h, "INSERT INTO f VALUES(1)");
    CHECK(dracula_sqlite_transaction(h, 2) == 0);
    CHECK(dracula_sqlite_transaction(h, 1) == 0);
    run(h, "INSERT INTO p VALUES(2)");
    run(h, "INSERT INTO f VALUES(3)");
    CHECK(dracula_sqlite_transaction(h, 2) == SQLITE_CONSTRAINT);
    CHECK(dracula_sqlite_transaction(h, 3) == 0);
    CHECK(scalar(h, "SELECT count(*) FROM p") == 1);
    CHECK(dracula_sqlite_transaction(h, 1) == 0);
    run(h, "INSERT INTO p VALUES(2)");
    CHECK(dracula_sqlite_prepare(h, BYTES("INSERT OR ROLLBACK INTO p VALUES(1)"), 0) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_CONSTRAINT);
    CHECK(dracula_sqlite_finish(h, change, 2) == SQLITE_CONSTRAINT);
    CHECK(dracula_sqlite_prepare(h, BYTES("INSERT INTO p VALUES(4)"), 0) == SQLITE_ABORT);
    CHECK(dracula_sqlite_transaction(h, 2) == SQLITE_ABORT);
    CHECK(dracula_sqlite_transaction(h, 3) == 0);
    CHECK(scalar(h, "SELECT count(*) FROM p") == 1);
    CHECK(dracula_sqlite_transaction(h, 4) == 0);
    if (sqlite3_libversion_number() >= 3035000) {
        CHECK(dracula_sqlite_prepare(h, BYTES("INSERT INTO p VALUES(2),(3) RETURNING id"), 0) == 0);
        CHECK(dracula_sqlite_step(h) == SQLITE_ROW && dracula_sqlite_step(h) == SQLITE_ROW);
        CHECK(dracula_sqlite_step(h) == SQLITE_DONE);
        CHECK(dracula_sqlite_finish(h, change, 2) == 0 && change[0] == 2 && change[1] == 3);
    }
    CHECK(dracula_sqlite_transaction(h, 3) == 0);
    CHECK(scalar(h, "SELECT count(*) FROM p") == 1);
    CHECK(dracula_sqlite_close(h) == 0);
}

static void limits(void) {
    uint64_t handles[32], other;
    int64_t change[2];
    for (int i = 0; i < 32; ++i) handles[i] = memory();
    CHECK(dracula_sqlite_open(BYTES(":memory:"), 0, 0, &other, 1) == SQLITE_FULL);
    for (int i = 0; i < 32; ++i) CHECK(dracula_sqlite_close(handles[i]) == 0);
    uint64_t h = memory();
    CHECK(h != handles[0] && dracula_sqlite_close(handles[0]) == SQLITE_MISUSE);
    CHECK(dracula_sqlite_prepare(h, (const uint8_t *)"sql", 65537, 0) == SQLITE_TOOBIG);
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT ?"), 1) == 0);
    CHECK(dracula_sqlite_bind(h, 1, SQLITE_BLOB, 0, 0, (const uint8_t *)"", 1048577) == SQLITE_TOOBIG);
    CHECK(dracula_sqlite_finish(h, change, 2) == 0);
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT zeroblob(1048577)"), 0) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_TOOBIG);
    CHECK(dracula_sqlite_finish(h, change, 2) == SQLITE_TOOBIG);
    CHECK(dracula_sqlite_prepare(h, BYTES(
        "WITH RECURSIVE r(x) AS (VALUES(1) UNION ALL SELECT x+1 FROM r WHERE x < 5000000) "
        "SELECT sum(x) FROM r"), 0) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_INTERRUPT);
    CHECK(dracula_sqlite_finish(h, change, 2) == SQLITE_INTERRUPT);
    CHECK(scalar(h, "SELECT 8") == 8);
    CHECK(dracula_sqlite_close(h) == 0);
}

static void disk(void) {
    uint64_t h = 0, writer = 0;
    int64_t change[2];
    CHECK(dracula_sqlite_open(BYTES("file::memory:?cache=shared"), 0, 0, &h, 1) != 0);
    CHECK(dracula_sqlite_open(BYTES(":memory:\0bad"), 0, 0, &h, 1) != 0);
    CHECK(dracula_sqlite_open(BYTES(":memory:"), 1, 0, &h, 1) != 0);
    CHECK(dracula_sqlite_open(BYTES(":memory:"), 0, 60001, &h, 1) != 0);
    CHECK(dracula_sqlite_open(BYTES("."), 0, 0, &h, 1) != 0);
#ifdef _WIN32
    CHECK(dracula_sqlite_open(BYTES("NUL.txt"), 0, 0, &h, 1) != 0);
    CHECK(dracula_sqlite_open(BYTES("coM1 .db"), 0, 0, &h, 1) != 0);
    CHECK(dracula_sqlite_open(BYTES("test.db:stream"), 0, 0, &h, 1) != 0);
    char dir[64];
    snprintf(dir, sizeof dir, "sqlite-test-%lu-%llu", GetCurrentProcessId(), GetTickCount64());
    CHECK(CreateDirectoryA(dir, NULL) && SetCurrentDirectoryA(dir));
#else
    char dir[] = "sqlite-test-XXXXXX";
    CHECK(mkdtemp(dir) && chdir(dir) == 0);
    CHECK(symlink("real.db", "link.db") == 0);
    CHECK(dracula_sqlite_open(BYTES("link.db"), 0, 0, &h, 1) != 0);
    CHECK(unlink("link.db") == 0 && access("real.db", F_OK) != 0);
#endif
    CHECK(dracula_sqlite_open(BYTES("notes.db"), 1, 0, &h, 1) != 0);
    CHECK(dracula_sqlite_open(BYTES("notes.db"), 0, 0, &h, 1) == 0);
    run(h, "CREATE TABLE t(x)");
    CHECK(dracula_sqlite_open(BYTES("notes.db"), 0, 15, &writer, 1) == 0);
    CHECK(scalar(writer, "PRAGMA busy_timeout") == 15);
    CHECK(dracula_sqlite_transaction(h, 1) == 0);
    run(h, "INSERT INTO t VALUES(10)");
    CHECK(dracula_sqlite_transaction(writer, 1) == SQLITE_BUSY);
    CHECK(dracula_sqlite_close(h) == 0); // Uncommitted writes roll back on close.
    CHECK(scalar(writer, "SELECT count(*) FROM t") == 0);
    run(writer, "INSERT INTO t VALUES(12)");
    CHECK(dracula_sqlite_close(writer) == 0);
    CHECK(dracula_sqlite_open(BYTES("notes.db"), 1, 0, &h, 1) == 0);
    CHECK(dracula_sqlite_transaction(h, 4) == 0);
    CHECK(scalar(h, "SELECT x FROM t") == 12);
    CHECK(dracula_sqlite_transaction(h, 2) == 0);
    CHECK(dracula_sqlite_prepare(h, BYTES("INSERT INTO t VALUES(11)"), 0) == 0);
    CHECK(dracula_sqlite_step(h) == SQLITE_READONLY);
    CHECK(dracula_sqlite_finish(h, change, 2) == SQLITE_READONLY);
    CHECK(dracula_sqlite_prepare(h, BYTES("SELECT 1"), 0) == 0);
    CHECK(dracula_sqlite_close(h) == 0);
    CHECK(remove("notes.db") == 0);
#ifdef _WIN32
    CHECK(SetCurrentDirectoryA("..") && RemoveDirectoryA(dir));
#else
    CHECK(chdir("..") == 0 && rmdir(dir) == 0);
#endif
}

#ifdef _WIN32
static DWORD WINAPI worker(void *context) {
#else
static void *worker(void *context) {
#endif
    uint64_t foreign = *(uint64_t *)context;
    uint64_t own = memory();
    CHECK(own != foreign);
    CHECK(dracula_sqlite_close(foreign) == SQLITE_MISUSE);
    CHECK(scalar(own, "SELECT 7") == 7);
    CHECK(dracula_sqlite_close(own) == 0);
    return 0;
}

int main(void) {
    uint64_t main_db = memory();
#ifdef _WIN32
    HANDLE thread = CreateThread(NULL, 0, worker, &main_db, 0, NULL);
    CHECK(thread && WaitForSingleObject(thread, 10000) == WAIT_OBJECT_0);
    CloseHandle(thread);
#else
    pthread_t thread;
    CHECK(!pthread_create(&thread, NULL, worker, &main_db) && !pthread_join(thread, NULL));
#endif
    CHECK(dracula_sqlite_close(main_db) == 0);
    values();
    policy();
    transactions();
    limits();
    disk();
    printf("SQLite %s passed values, policy, transactions, limits, disk and thread ownership.\n", sqlite3_libversion());
    return 0;
}
