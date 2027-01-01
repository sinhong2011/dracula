# Local notes with SQLite

Save a note in a native editor, archive it in a WebView and reopen the app to restore it. The [SQLite template](../examples/sqlite/main.blood) uses the same database for both controls. It includes English, Traditional Chinese and Simplified Chinese and a native list for machines without a working WebView.

![Traditional Chinese notes on Windows at 150% scaling](images/sqlite-notes-windows.png)

## Try the app

Install the [native CLI with Blood 0.0.30](blood-0.0.30.md) and run this command in a directory where `Notes` does not yet exist. The published v0.5.0 kit predates the template.

```sh
dracula new Notes --template sqlite --run
```

1. Enter a note and press **Save** or Enter. Use the language selector to change the labels without losing a draft.
2. Choose **Archive**, then **View archive** at the bottom. Close the app.
3. Run `dracula run --project Notes` and open the archive again. Choose **Restore**, then **Back to notes**.

The [native model](../examples/sqlite/notes.blood) reads at most 13 rows at once, displays 12 and uses the extra row to decide whether to offer **Next**. Notes contain a single line of up to 512 UTF-8 bytes. The UI keeps a failed draft. The [WebView](../examples/sqlite/page.blood) inserts note bodies as text, including strings that look like HTML.

## Add native storage

For an existing managed project, run `dracula add sqlite` in the app directory. This adds the database package independently of WebUI. Provide `dracula.sqlite.Host` at the native entry point. The following function can also run headlessly.

```blood
fn save(title: str) -> bool needs { dracula.sqlite.Host } {
    let .Some(path) = dracula.sqlite.data_path("ExampleJournal", "journal.db") else { return false }
    let .Ok(db) = dracula.sqlite.Database.open(path) else { return false }
    defer { let _ = db.close() }
    let setup = dracula.sqlite.Statement { sql: "CREATE TABLE IF NOT EXISTS entries (title TEXT)" }
    let add = dracula.sqlite.Statement { sql: "INSERT INTO entries VALUES (?)", params: [.Text(title.clone())] }
    db.transaction([move setup, move add]) is .Ok(_)
}
```

Use one connection per owner thread. Keep it open across operations and close it before the thread exits. The template registers a [service](../pkg/dracula_sqlite/plugin.blood) that does this at startup and shutdown. Calls run synchronously. Run expensive work on a worker with its own connection and send the results back to the UI. The default busy timeout is zero. Use `Options { busy_timeout_ms: 500 }` to wait up to half a second for locks, or `Options { read_only: true }` to open an existing database without writes.

### Storage location

`data_path(app, name)` creates the app directory and returns a path. Projects generated from this template use a stable `DATA_DIR` based on the original project name. Projects created with identical names share a directory by default. Choose a distinct, permanent app ID before distributing an app. Changing it later requires moving or migrating existing data.

| Platform | Data root | Link dependency |
| --- | --- | --- |
| Windows | Local AppData | Windows SDK and system WinSQLite3 |
| macOS | `~/Library/Application Support` | System SQLite |
| Linux | Absolute `XDG_DATA_HOME` or `~/.local/share` | `libsqlite3-dev` on [Ubuntu](linux.md) |

The path beneath the root is `Dracula/app-<app>/<name>`. Use ASCII letters, digits, underscores, hyphens and periods with a leading letter, up to 100 bytes per component. Use a lowercase `.db`, `.sqlite` or `.sqlite3` suffix. For an ephemeral database use `Database.open(":memory:")`. An explicit path passed to `Database.open` is a native app decision. Use a trusted, stable parent directory. The database is a regular SQLite file without built-in encryption.

### Query, execute and batch

| Method | Result |
| --- | --- |
| `db.execute(sql, params)` | One `Change` with direct `changes` and the connection's `last_insert_id`. Consumes any returned rows. |
| `db.query(sql, params)` | `Rows` with ordered `columns` and positional `rows`. Duplicate column names survive. A deferred transaction covers decoding so a failed `RETURNING` read rolls back the write. |
| `db.transaction(statements)` | One `Change` per statement after a successful commit. An immediate transaction rolls back on statement or commit failure. |

Use one statement per SQL string. Bind values by SQLite parameter index. The number of supplied values must match exactly. SQL transaction control, attaching databases and loading extensions are disabled. Use the batch API for changes that must commit together. See the [native tests](../pkg/dracula_sqlite/sqlite_tests.blood) for examples.

- `Value` preserves NULL, signed 64-bit integers, finite doubles, UTF-8 text and byte vectors. An empty blob, an empty string and NULL remain distinct.
- `Error.Sqlite(code)` reports the SQLite primary result code. Other errors identify a closed connection, invalid text, a non-finite number or a result limit. The engine version depends on the operating system. Check support for features such as `RETURNING` on the oldest machine you ship to.
- The host limits each thread to 32 connections. Per statement it allows 64 KiB of SQL, 128 columns, 128 parameter indexes, 1 MiB per SQLite value or encoded row and roughly 10 million virtual machine instructions. The instruction count is not a wall-clock timeout.
- A batch accepts up to 1,024 statements. A query buffers up to 16,384 rows, 131,072 cells and 8 MiB of text, blobs and column names. Use pagination for larger results.

## WebView permissions

The [plugin registry](services.md) grants `list`, `archive` and the `changed` event to this trusted page. Native code validates the payload and limits moves to visible rows. It matches the old archive state in the SQL update to reject a duplicate click. New notes come from the native editor. The web client never receives a database handle, path or SQL endpoint. Keep generated HTML in the [isolated preview](bridge.md#choose-the-content-boundary).

```js
const notes = dracula.plugin('sqlite')
const stop = notes.on('changed', paint)
paint(await notes.call('list', {}))
```

Choose your own methods in `dracula.sqlite.plugin(methods, events)` and grant only what the page needs. For other applications the host supplies the operations and validates their payloads. A native-only database needs no plugin registration.

## Run the checks

Start at the root of the Dracula checkout with dependencies cached. Use the absolute path of your native CLI in the desktop check.

- Run `dracula test` for the [database](../pkg/dracula_sqlite/sqlite_tests.blood), [plugin](../pkg/dracula_sqlite/plugin_tests.blood) and [notes model](../examples/sqlite/notes_tests.blood) tests.
- Run `blood run tools/desktop_smoke.blood -- /absolute/path/to/dracula sqlite` in a desktop session to create a disposable project, package it and launch the extracted app twice. Its [test entry](../examples/sqlite/smoke.blood) uses a private database and checks eight rejected operations on each launch.
- The [Linux window test](../tools/linux_web_window_test.py) uses the unmodified executable under Xvfb. It types a note, clicks the native and web controls and checks the database through an independent connection.
