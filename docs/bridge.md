# A native window with an interactive WebView

Available on `main` with Blood 0.0.26. The v0.5.0 download predates this template.

The [shared counter](../examples/bridge/main.blood) keeps one value in Blood. Press **+1 from web** to invoke a native method, then press **Reset** in the native toolbar. Both counts change. **Auto +5** starts a stream. Press **Stop** before the fifth update to cancel it. An HTML chart from a model belongs in the [isolated reply preview](genui.md), which keeps scripts and messaging disabled.

## Run the example

From a checkout in PowerShell 7, use a new folder.

```powershell
./dracula.ps1 new ../SharedCounter --template bridge
Set-Location ../SharedCounter
./dracula.ps1 dev
```

On Windows x64 the CLI prepares a pinned WebView2 SDK, verifies its hashes, and places the loader and notices alongside the program. Install the [WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2/) on the target machine. Build online once before using `dev --offline`. macOS uses system WebKit.

On Linux x64, [install GTK 4 and WebKitGTK 6.0](linux.md#run-webui-in-a-gtk-window) before building. Press **+1 from Blood** and **+1 from web** once each. The native row and the web row should both read 2. A build without browser headers keeps the native controls usable and shows a notice in place of the web row.

![Linux shared counter with Blood and WebKitGTK both showing 2](images/bridge-linux.png)

From a framework checkout, use `./dracula.ps1 add web --project <directory>` to add the dependency to an existing managed project. This leaves application code alone. Use the current checkout's CLI to build older workspaces that lack the WebView2 helper. If building with Blood directly on Windows, [stage the SDK](../tools/webview2.ps1) in the developer shell before compiling. A Windows build without the SDK uses the fallback.

Use [signed extensions](extensions.md) to replace a tool in a running application. Only `AppPage.extensions` includes the loader. Route `call.is_extension()` to the native extension manager. The `dracula.extensions.` prefix is reserved in v2 contracts.

The `plugin.` prefix belongs to [native services](services.md#connect-a-trusted-page). Generated v2 contracts reject that prefix for ordinary methods, streams and events. Dispatch `call.is_plugin()` frames to the service registry before the generated handler.

## Bundle web files

Use the [TypeScript template](typescript.md) to bundle a module graph with the CLI. The plain JavaScript `bridge` template uses version 1 and keeps the page in [`web/index.html`](../examples/bridge/web/index.html), [`web/style.css`](../examples/bridge/web/style.css) and [`web/counter.js`](../examples/bridge/web/counter.js). Edit those files and list them in [`dracula.web.json`](../examples/bridge/dracula.web.json). This example adds an optional local image.

```json
{
  "version": 1,
  "html": "web/index.html",
  "styles": ["web/style.css"],
  "scripts": ["web/counter.js"],
  "assets": { "icon": "web/icon.svg" }
}
```

Use an HTML fragment with a placeholder such as `<img src="{{asset:icon}}" alt="">`. In CSS, use `url("{{asset:icon}}")`. The packer embeds PNG, JPEG, WebP, GIF, AVIF and SVG images as data URLs. Put script and style content in the separate files. Keep asset paths relative to the project and under `web/`. The reader rejects links, duplicate paths and directory traversal. The limits are 128 source files and 512 KiB each for the combined source and the final UTF-8 fragment, including the injected web runtime and expanded images.

Styles and scripts run in manifest order. Each script shares a single function body with the other scripts. The runtime passes `root`, a scoped `dracula` API and an `AbortSignal` named `signal`. For example, an app can own a timer for the lifetime of its current page.

```js
const output = root.querySelector('output')
const render = ({ count }) => { output.textContent = String(count) }
dracula.on('counter.changed', render)
const timer = setInterval(() => {
  dracula.call('counter.add', { delta: 0 }).then(render).catch(console.error)
}, 5000)
return () => clearInterval(timer)
```

PowerShell 7 generates `app/dracula_assets.blood` with a `PAGE` constant. Commit the generated file for direct Blood builds. The project CLI regenerates it for `build`, `run`, `dev` and `package`. Use `assets --check` in CI for a read-only comparison. `check`, `lint` and `test` also detect stale assets.

```powershell
./dracula.ps1 assets
./dracula.ps1 assets --check
./dracula.ps1 dev --offline
```

For [version 2](typescript.md#entry-and-imports), replace `styles` and `scripts` with a single `entry` module. Import the generated `web/dracula.ts` and styles from there. If you already run another bundler, version 1 can load its self-contained output from `web/dist/app.js`. The CLI never runs a frontend command from a manifest.

## Refresh a running page

Try changing a button label in `web/index.html` while the counter is running. The native count remains in the same process. The dedicated [development entry](../examples/bridge/dev.blood) receives changes through a private pipe to the CLI. It uses the same content policy as the packaged app. A production launch uses `AppPage.trusted` without the development subscriber. Web previews of generated replies have neither scripts nor a message bridge.

| Saved change | Behaviour in `dracula dev` |
| --- | --- |
| CSS only | Update the stylesheet in place. Existing DOM nodes, subscriptions and local JavaScript state survive. |
| Markup or script | Mount the new page and restore matching input values, selections, focus, carets and scroll positions. Use stable `id`, `data-key` or `data-dracula-key` attributes. Password, file and hidden input values are excluded. |
| Invalid manifest or unsafe closing tag | Reject the save and keep the last valid generated file. |
| JavaScript syntax error or synchronous mount failure | Keep the previous view running and report the error. Correct the source and save again. Version 1 checks syntax at mount time. Version 2 catches syntax and import errors during compilation. |
| Blood, bindings or a mix of frontend and native edits | Recompile and restart the preview after a successful build. |

Remounting aborts requests and streams started through the scoped `dracula` parameter, unsubscribes its listeners and calls the previous mount's optional cleanup function. Use `signal` with DOM listeners. Direct `window.dracula` calls, external effects and application globals need their own cleanup. A failed mount cannot undo changes already sent to Blood.

The bridge preview builds as `dist/<name>-web-dev` with a platform extension where applicable. `build --watch` always publishes a fresh native executable for web edits. To add live updates to an existing project, follow the template's `dev.blood` entry and its [frame loop](../examples/bridge/main.blood). Without that entry, `dev` rebuilds on web saves.

## When a WebView works but looks empty

On Windows, Blood draws its native layer above the WebView2 child window. A solid background on a parent of `v.surface` can hide the entire page while JavaScript and the bridge keep working. In this [editor](../examples/extensions/main.blood), the status already said “Word count is active” when the editor was invisible.

| Background on parent | Background on native siblings |
| --- | --- |
| ![The editor is covered](images/web-covered-windows.png) | ![The editor and seven-word count are visible](images/web-draft-windows.png) |

Leave the slot and its ancestors transparent. Apply the fill to the native header, footer or fallback instead. Existing projects keep their own view files during `dracula update`. Check the [file monitor](../examples/services/main.blood) or [notes](../examples/sqlite/main.blood) if your original template painted the whole window.

Use [SurfaceProbe](../pkg/dracula_web/surface_probe.blood) with `step_with` in a scene test. This is the check used by the [counter](../examples/bridge/surface_tests.blood).

```blood
let probe = dracula.web.SurfaceProbe { slot: SLOT }
let _ = scene.step_with(app, mut probe, ui.OutlineText {}, draw)
assert probe.clear()
```

A visible slot with `probe.background` set has an explicit fill, hover or pressed background, gradient or vibrancy on the slot or a parent. The value is the closest matching node ID. The probe inspects styles, so check the rendered window as well for custom drawing, overlapping siblings and browser startup errors.

## Choose the content boundary

| Content | Page and view | Behaviour |
| --- | --- | --- |
| Application code you bundle | `AppPage.trusted`, `AppView` | Inline application scripts, local requests and events |
| Generated or user-controlled HTML | `Html.parse`, `Preview` | Script execution and the native bridge disabled |

Both use self-contained documents. The app policy disallows remote resources, frames, workers, form submission and external connections. Each host blocks external navigation and opens a fresh browser view when trust mode changes. Never put model output, arbitrary HTML or a URL into `AppPage.trusted`. Pass values as typed data and use DOM text nodes to display them. A page has exactly the operations your handler implements. Validate arguments and user permissions there.

## Connect a native model

1. Bundle a trusted fragment once. Pass the same [locale](system-fonts.md#webui) to `AppPage.trusted(fragment, dark, lang)` and `dracula.palette(dark, lang)`. The page receives the Dracula theme and `window.dracula` before its own scripts run. Declare a transparent `v.surface` where the web content should go.
2. Provide `dracula.SystemFontHost`, `ui.WindowHost`, `dracula.web.Host` and `dracula.web.AppHost` in `main`. Set `fonts: dracula.system_fonts()` in your window options once before the loop to enable [system fonts](system-fonts.md) for the native layer. Open the [single-window runner](../pkg/dracula_web/desktop.blood) with `let runner = dracula.web.open_runner<Msg>()` and register `defer dracula.web.close_runner(mut runner)`. Then create `let view = dracula.web.AppView.new(slot)` and register `defer view.close()` so the view closes first. Use one owner per slot.
3. Drive the window with `dracula.web.next(mut runner, options, mut app, draw, update)`. A normal close returns `false`. Catch `dracula.web.WindowFailed` to report a window or rendering failure, as in the [counter](../examples/bridge/main.blood). Call `view.sync(mut runner, page)` on the UI thread inside the loop after each committed frame. The view follows the clip and position. Omitting the slot hides the page. Changing the trusted document resets its script context and discards queued messages.
4. Construct `let api = BridgeApi.new()` once. When `.Visible`, drain frames with `view.take_frame()`, dispatch with `api.accept`, then run `api.pump` once. The generated dispatcher checks each request and serializes the result. The application handler owns permissions and business rules.
5. When the native count changes, send `api.emit_counter_changed(view, Count { count: app.state.count })` and invalidate the native UI. The send result reports acceptance by the host. For delivery confirmation, send an explicit acknowledgement from the page.

The [implementation](../pkg/dracula_web/app.blood) caps a document fragment at 512 KiB and each UTF-8 message at 64 KiB. Each view queues 32 messages, plus 32 reserved slots for short cancellation frames. The [page client](../pkg/dracula_web/runtime.blood) allows 32 pending requests across calls and streams. It rejects a request after 30 seconds without progress. Each request carries its own opaque ID.

## Share types between Blood and TypeScript

In the generated project, **edit two input files**. Define the wire fields in [`app/contract.blood`](../examples/bridge/contract.blood). In the framework checkout the example uses `namespace bridge` and keeps these files next to its package manifest.

```blood
namespace app

@derive(Copy, std.Json)
struct Change { delta: i64 }

@derive(Copy, std.Json)
struct Count { count: i64 }

@derive(Copy, std.Json)
struct Sequence { steps: u64, delay_ms: u64 }
```

List the operations that the page may use in [`dracula.bridge.json`](../examples/bridge/dracula.bridge.json). The state stays on the native side. Only the named input, output and event records cross the bridge.

```json
{
  "version": 2,
  "state": "Model",
  "calls": {
    "counter.add": { "handler": "increment", "input": "Change", "output": "Count" }
  },
  "streams": {
    "counter.run": { "handler": "count_up", "input": "Sequence", "chunk": "Count", "output": "Count" }
  },
  "events": { "counter.changed": "Count" }
}
```

Implement methods in [`app/main.blood`](../examples/bridge/main.blood). The compiler checks the handler's arguments and return type when it checks the generated dispatcher. The example uses a zero delta to read the initial value.

```blood
fn increment(mut model: Model, move change: Change) -> Result<Count, str> {
    if change.delta < 0 || change.delta > 1 || model.count + change.delta > 1000000 {
        return .Err { error: "Invalid delta" }
    }
    model.count += change.delta
    .Ok { value: Count { count: model.count } }
}
```

Run these commands in the project directory. The first generates [`app/dracula_bindings.blood`](../examples/bridge/dracula_bindings.blood) and [`web/dracula.ts`](../examples/bridge/web/dracula.ts). Commit both. The second checks for drift without writing files, and the third checks the native code.

```powershell
./dracula.ps1 bindings
./dracula.ps1 bindings --check
./dracula.ps1 check
```

`dev` and `build --watch` regenerate v2 bindings on changes. One-off builds, `run`, `check`, `lint`, `test` and `package` require current bindings. If you remove the manifest or switch to v1, first migrate callers and remove the generated v2 dispatcher. A stale dispatcher could otherwise keep removed methods accessible.

Generation only requires PowerShell 7. Compile the client into your inline script with your frontend toolchain. The stock example uses the same runtime directly so it can run without Node. The generated module also exports `RecordData`, `CallInput`, `CallOutput` and `EventData` for consumer code.

```ts
import { call, on } from './dracula.js'

const stop = on('counter.changed', ({ count }) => {
  document.querySelector('output')!.textContent = String(count)
})
const { count } = await call('counter.add', { delta: 1 })
// When disposing the view
stop()
```

### Field types and validation

| Blood field | TypeScript | Wire rule |
| --- | --- | --- |
| `str`, `bool` | `string`, `boolean` | No coercion |
| `i64`, `u64` | `number` | Safe integers, unsigned values must also be nonnegative |
| `f64` | `number` | Finite values |
| Named record | `RecordData<'Count'>` for `Count` | Exactly the declared fields |
| `Vec<T>` | `T[]` | Dense list, each element checked |
| `Option<T>` | `T \| null` | The key is required. Use `null` for an absent value |

For example, `struct Batch { items: Vec<Item>, note: Option<str> }` accepts a list with `"note": null`. Omitting `note` fails. Both the client and the native dispatcher validate data. Calling `window.dracula.call` directly still reaches the same native checks. A reply that exceeds 64 KiB after adding its envelope returns a short error with the original request ID.

Keep `contract.blood` limited to the namespace, line comments and `@derive(std.Json)` records. `Copy` is optional for eligible records. Use PascalCase names and keep methods, defaults and other declarations outside the file. The generator rejects recursive records and directly nested options. It allows 64 KiB of contract source, 128 records, 64 fields per record, 16 levels of type nesting and 256 calls, streams and events combined.

## Stream records and cancel work

An event reaches every subscriber on the page. A stream belongs to one request. Its iterator yields records in order. Its `result` promise carries a separate final record. Consume all chunks before awaiting the result, since native code waits for the next read before producing another chunk.

```ts
import { stream } from './dracula.js'

const controller = new AbortController()
const updates = stream('counter.run', { steps: 5, delay_ms: 500 }, { signal: controller.signal })
const stop = document.querySelector('button#run')!
const cancel = () => controller.abort()
stop.addEventListener('click', cancel)
try {
  for await (const { count } of updates) console.log('Count', count)
  console.log('Finished', (await updates.result).count)
} catch (error) {
  if (!controller.signal.aborted) throw error
} finally {
  stop.removeEventListener('click', cancel)
}
```

Calling `updates.cancel()`, breaking out of the loop or aborting the signal stops delivery. The page rejects pending reads and the result, then the native UI drops that request on receipt of the cancellation. `call(name, input, { signal })` also stops waiting for a single response. A synchronous Blood method already executing can finish and its state changes remain. Use a stream for work that must stop between steps.

Inside the native frame loop, process control messages before advancing work. The template checks send failures during verification.

```blood
let now = runner.now_ns()
for _ in 0..64 {
    let .Some(frame) = view.take_frame() else { break }
    let _ = api.accept(mut app.state, mut view, move frame, now)
}
let _ = api.pump(mut app.state, mut view, now)
```

The [scheduler](../pkg/dracula_web/streams.blood) visits each job at most once per pump. A handler receives the typed request and a `StreamContext` with `id`, `elapsed_ms`, `sent`, `received` and `ended`. Keep steps short. The handler runs on the UI thread.

| Return value | What happens next |
| --- | --- |
| `.Send(chunk)` | Wait for the next consumer read. At most one chunk per stream remains unacknowledged. |
| `.Pull` | Request one source record. The next invocation receives an item or observes `ctx.ended`. |
| `.Wait` | Try again on a later tick. Waiting alone does not reset the idle timer. |
| `.Done(output)` | Resolve the result and release the job. |
| `.Error(message)` | Reject outstanding reads and the result, then release the job. |

Replacing the page or closing its view discards queued work. Hiding the view pauses pumping. A cancellation stops future steps. If the handler launches external work, the application must also stop that work. Use `view.stream_active(id)` after pumping to track the request and release application-owned resources.

### Send records to Blood

Declare `source` for a page-to-native stream and `chunk` for native-to-page updates. Either or both may be present. The [packaged test](../tools/bridge_smoke.ps1) extends the template with an `items.stream` operation that echoes records, then returns the number received.

```json
{ "handler": "echo_items", "input": "Count", "source": "Item", "chunk": "Item", "output": "Report" }
```

The generated client requires `{ source }` for this operation. Pass an iterable or async iterable. Blood asks for one item at a time. Each item is validated on both sides. Reaching the end of input sets `ctx.ended`. A canceled stream calls the producer's optional `return()` method.

```blood
fn echo_items(mut _model: Model, move _input: Count, ctx: dracula.web.StreamContext,
    move item: Option<Item>) -> dracula.web.StreamStep<Item, Report> {
    if ctx.ended { return .Done(Report { reads: ctx.received }) }
    if move item is .Some(value) { return .Send(move value) }
    .Pull
}
```

Source-only handlers use `StreamStep<Report, Report>` when their output is `Report`. Use `.Pull` and `.Done` in that case and await the result directly. The client exports `StreamInput`, `StreamSource`, `StreamChunk` and `StreamOutput` for method-specific types.

### Existing clients

The `streams` section is optional in v2. Without it, continue using `view.take()` and `api.handle(mut app.state, view, call)`. They accept only single calls. Version 1 still generates a TypeScript client on request from flat JSON declarations with required string, finite number and boolean fields. Its build does not require a generated dispatcher. For manual dispatch, match `call.name`, decode `call.input<T>()`, validate the payload, and use `view.reply`, `view.reject` and `view.emit`. Return a JSON object for each successful request.

## Check the integration

From the framework root with a populated Blood cache, PowerShell 7, Node and the development dependencies in `web/docs` installed, run the following in a logged-in desktop session.

```powershell
./tools/web_add_tests.ps1 -Build
./tools/web_pack_tests.ps1
./tools/web_assets_tests.ps1 -Package
./tools/web_watch_tests.ps1
./tools/web_dev_tests.ps1
./tools/bindings_tests.ps1
./tools/bindings_contract_tests.ps1
./tools/bindings_client_tests.ps1
node --unhandled-rejections=strict --test tools/bridge_runtime_tests.mjs
./tools/bindings_native_tests.ps1 -Build
./tools/bridge_watch_tests.ps1
./tools/bridge_smoke.ps1
```

The native test deliberately assigns the wrong return type and checks the compiler diagnostic. The watcher test edits both inputs, verifies recovery after invalid edits and checks for extra builds. The last test compiles the generated client, packages a disposable app, verifies the archive and launches the extracted binary. It checks nested values, malformed requests, oversized replies, events, cancellation during a pending read, concurrent streams and duplex records. It then replaces a Traditional Chinese page with a Simplified Chinese page and closes the view with live jobs. It checks the document language, computed CSS font stack and native job counts across that switch.

The [button test](../examples/bridge/smoke.blood) runs the actual counter page, clicks **Auto +5**, stops at one, restarts, then checks **+1 from web** reaches seven. To run it directly, use a developer shell with Blood 0.0.26 and cached dependencies.

```powershell
$null = New-Item -ItemType Directory -Path ./dist -Force
if ($IsWindows) { ./tools/webview2.ps1 -Destination ./dist }
$exe = if ($IsWindows) { './dist/bridge-smoke.exe' } else { './dist/bridge-smoke' }
blood build bridge.smoke.main --dev --frozen -o $exe
if ($LASTEXITCODE) { throw 'Build failed' }
& $exe
if ($LASTEXITCODE) { throw "Button check failed ($LASTEXITCODE)" }
```

The [Windows](../tools/web_win_test.c) and [macOS](../tools/web_mac_test.m) harnesses cover host isolation, startup messages, size limits, queue order and view replacement. Their build commands are at the top of each file.

The [Linux harness](../tools/linux_web_tests.c) checks WebKitGTK with separate, ephemeral views for trusted and generated content. It verifies that a preview with no page-supplied content policy cannot run JavaScript or fetch a loopback image. It also checks clipping, queue pressure, cancellation and replacement of a trusted page with a preview.

On Linux, the [window test](../tools/linux_web_window_test.py) clicks both rows, checks that both counters change and reset together, then repeats the clicks after resizing the window. The [Linux guide](linux.md#verification-and-boundaries) includes the commands and tested display backends.

For an independent browser check, run `node --unhandled-rejections=strict --test tools/web_runtime_tests.mjs` with Playwright, Chromium and WebKit installed. It runs the page runtime under the same content policy and checks mount failures, remounts, keyed fields and disposal. The desktop tests above exercise the actual native transport.
