# Native service plugins

The [file monitor](../examples/services/main.blood) runs a file watcher and a tray icon in one native window. The embedded page can ask for the latest change. It cannot select a path, read the file or control the tray. Use a checkout of `main` with Blood 0.0.26 and PowerShell 7. The v0.5.0 download predates this example.

For database-backed apps, try the [SQLite notes template](sqlite.md). Its WebView can list the current page and move a visible note. It cannot choose a database or run SQL. The same [native package](../pkg/dracula_sqlite/sqlite.blood) also works without a WebView.

## Run the monitor

```powershell
./dracula.ps1 new ../FileMonitor --template services
Set-Location ../FileMonitor
./dracula.ps1 run
```

In a second terminal, open the new project directory. Create a new `notes.txt`, save an edit, then remove the file you created. Allow a moment between changes. Both rows should show **created**, **modified** and **removed** with matching sequence numbers. **Refresh** asks Blood for the current status without advancing the count. If a tray icon is available, select **Hide window** and use **Show monitor** to bring it back. Quit from the window or the tray.

The template uses the process working directory. A packaged program can start elsewhere. Choose a trusted absolute local path in your application. A missing file is a valid starting point. The [watcher](../pkg/dracula_watch/watch.blood) rejects directories and final symlinks. Its checks do not establish a sandbox for parent directories.

For an existing managed project, run the commands you need from the framework checkout. The watcher can run on its own.

```powershell
./dracula.ps1 add watch --project ../MyApp
./dracula.ps1 add tray --project ../MyApp
./dracula.ps1 add web --project ../MyApp
```

Keep the packages on the same revision. The optional service packages use the `dracula` core. If you manage package sources yourself, include that dependency and provide the corresponding Blood host effects. See the [WebView prerequisites](bridge.md#run-the-example) for platform setup.

## Register services and grant access

1. Choose a service type for [`dracula.Plugins.new<T>()`](../pkg/dracula/plugins.blood). The example uses an enum with a variant for each adapter.
2. Call `install` before startup. Each service declares its required capabilities and available methods and events. The app grants the exact capabilities and a subset of the operations. Empty method and event lists keep the service native-only. Check the result of every installation.
3. Call `run(lifecycle, body)`. Services start in registration order. A failed start skips the body and stops the partially started service and earlier services in reverse order. The same reverse cleanup runs when the body returns. Make stop safe after partial initialization.
4. In the body, call `running.visit` on each native tick. Keep callbacks short. Only a running registry accepts method calls or publishes events.

The monitor grants access to a single query and event.

```blood
let plugins = dracula.Plugins.new<Adapter>()
let watch = dracula.watch.Service.new("notes.txt")
let access = dracula.PluginAccess {
    capabilities: ["file-metadata"],
    methods: ["status"],
    events: ["changed"]
}
if plugins.install(dracula.watch.plugin(), .Watch(move watch), move access) is .Err(_) { return 9 }
```

| Service | Native behaviour | Web grants in the example |
| --- | --- | --- |
| [Watch](../pkg/dracula_watch/plugin.blood) | `poll(runner.now_ns())` samples file identity, size and timestamps at most once every 100 ms. Changes between samples may coalesce. A persistent error emits once, followed by recovery when sampling succeeds. | `status({})` and `changed` carry only `sequence` and `change`. A fresh monitor starts at `0` and `ready`. |
| [Tray](../pkg/dracula_tray/plugin.blood) | `poll()` returns native show and quit actions. Optional startup leaves the window usable if registration fails. Stop closes only an icon the adapter installed. | None. Granting the native `tray` capability alone leaves even the declared `status` method inaccessible to the page. |

Use unique service names. Names and list entries are case-sensitive ASCII identifiers of 1–40 characters, starting with a letter and continuing with letters, digits, underscores or hyphens. `constructor` and `prototype` are reserved. Each list accepts up to 128 distinct entries.

## Connect a trusted page

```js
const watch = dracula.plugin('watch')
const unsubscribe = watch.on('changed', paint)
paint(await watch.call('status', {}))
```

See [the page](../examples/services/page.blood) for validation and handling late replies. Unsubscribe when disposing of a listener. The generated v2 TypeScript client also exports `plugin(name)`. Inputs are JSON objects. Replies and events have type `unknown` until your client validates them.

On the native side, route every `call.is_plugin()` frame through [`view.dispatch_plugin`](../pkg/dracula_web/plugins.blood) before handling ordinary bridge operations. This includes direct calls to `plugin.watch.status`. The registry checks the grant. Your callback must validate the input, for example with `call.empty_input()`, then reply or reject once. Use `view.emit_plugin` for granted topics. The monitor sends the latest snapshot when the page becomes visible again.

Plugin methods take one request and return one reply. Use the [typed bridge](bridge.md#stream-records-and-cancel-work) for streams. Reserve the `plugin.` prefix for services. Only trusted application pages get this bridge. Keep model output in the [isolated preview](genui.md).

These checks govern initialization and WebView routing. Native adapters are trusted code compiled into the process with the host effects provided by your app. Loading independently signed plugins at runtime remains a [separate capability](framework-comparison.md).

## Verify a packaged app

Run these checks from the checkout. The last command requires an interactive desktop with a tray and WebView. It works in a temporary project, verifies the archive checksum and launches the extracted executable.

```powershell
./tools/watch_add_tests.ps1 -Build
./tools/services_smoke.ps1
```
