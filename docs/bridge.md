# A native window with an interactive WebView

Available on `main` with Blood 0.0.26. The v0.5.0 download predates this template.

The [shared counter](../examples/bridge/main.blood) keeps one value in Blood. Press **+1 from web** to invoke a native method, then press **Reset** in the native toolbar. Both counts change. An HTML chart from a model belongs in the [isolated reply preview](genui.md), which keeps scripts and messaging disabled.

## Run the example

From a checkout in PowerShell 7, use a new folder.

```powershell
./dracula.ps1 new ../SharedCounter --template bridge
Set-Location ../SharedCounter
./dracula.ps1 dev
```

On Windows x64 the CLI prepares a pinned WebView2 SDK, verifies its hashes, and places the loader and notices alongside the program. Install the [WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2/) on the target machine. Build online once before using `dev --offline`. macOS uses system WebKit. Without a supported host the example keeps the native controls usable. Linux currently uses the unavailable stub.

From a framework checkout, use `./dracula.ps1 add web --project <directory>` to add the dependency to an existing managed project. This leaves application code alone. Use the current checkout's CLI to build older workspaces that lack the WebView2 helper. If building with Blood directly on Windows, [stage the SDK](../tools/webview2.ps1) in the developer shell before compiling. A Windows build without the SDK uses the fallback.

## Choose the content boundary

| Content | Page and view | Behaviour |
| --- | --- | --- |
| Application code you bundle | `AppPage.trusted`, `AppView` | Inline application scripts, local requests and events |
| Generated or user-controlled HTML | `Html.parse`, `Preview` | Script execution and the native bridge disabled |

Both use self-contained documents. The app policy disallows remote resources, frames, workers, form submission and external connections. Each host blocks external navigation and opens a fresh browser view when trust mode changes. Never put model output, arbitrary HTML or a URL into `AppPage.trusted`. Pass values as typed data and use DOM text nodes to display them. A page has exactly the operations your handler implements. Validate arguments and user permissions there.

## Connect a native model

1. Bundle a trusted fragment once. It receives the Dracula theme and `window.dracula` before its own scripts run. Declare a transparent `v.surface` where the web content should go.
2. Provide `ui.WindowHost`, `dracula.web.Host` and `dracula.web.AppHost` in `main`. Create `dracula.web.AppView.new(slot)` on the UI thread and defer its close before the runner shuts down. Use a single owner for each slot.
3. Call `view.sync(mut runner, page)` after each committed frame. The view follows the clip and position. Omitting the slot hides the page. Changing the trusted document resets its script context and discards queued messages.
4. When `.Visible`, read a bounded number of calls with `view.take()`. Match `call.name`, decode `call.input<T>()` with a Blood record deriving `std.Json`, validate domain constraints and use `view.reply` or `view.reject`. Return a JSON object for a successful call.
5. After the native state changes, publish an object with `view.emit` and invalidate the native UI. The send result reports acceptance by the host. For delivery confirmation, send an explicit acknowledgement from the page.

The [implementation](../pkg/dracula_web/app.blood) caps a document fragment at 512 KiB, each UTF-8 message at 64 KiB and the incoming queue at 32 messages per view. The [page client](../pkg/dracula_web/runtime.blood) allows 32 pending calls and rejects after 30 seconds without a response. Each call carries its own opaque ID. Avoid routing high-frequency updates through one request per frame.

## Generate a TypeScript client

The template includes [dracula.bridge.json](../examples/bridge/dracula.bridge.json) and [web/dracula.ts](../examples/bridge/web/dracula.ts). After editing the schema in your project, run the first command locally and the second in CI.

```powershell
./dracula.ps1 bindings
./dracula.ps1 bindings --check
```

Generation only requires PowerShell. Compile this client into your inline application script using your frontend toolchain. The stock example uses the same runtime directly so it can run without Node.

```ts
import { call, on } from './dracula.js'

const stop = on('counter.changed', ({ count }) => {
  document.querySelector('output')!.textContent = String(count)
})
const { count } = await call('counter.add', { delta: 1 })
// When disposing the view
stop()
```

The v1 schema defines flat records with required string, finite number and boolean fields. The client checks the names and shapes at runtime. The schema is maintained explicitly. Native dispatch, numeric ranges and authorization stay in Blood. Nested records, binary streams and automatic discovery of native methods are outside v1.

## Check the integration

From the framework root with a populated Blood cache, PowerShell 7, Node and the development dependencies in `web/docs` installed, run the following in a logged-in desktop session.

```powershell
./tools/web_add_tests.ps1 -Build
./tools/bindings_tests.ps1
./tools/bridge_smoke.ps1
```

The last test creates a disposable project, compiles the generated client, packages the app, verifies the archive and launches the extracted binary. It checks unknown and invalid requests, a successful call, a native event and a final acknowledgement. The [Windows](../tools/web_win_test.c) and [macOS](../tools/web_mac_test.m) harnesses cover host isolation, startup messages, size limits, queue order and view replacement. Their build commands are at the top of each file.
