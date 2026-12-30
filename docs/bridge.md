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
4. Construct `let api = BridgeApi.new()` once. When `.Visible`, drain a bounded number of calls with `view.take()` and pass each one to `api.handle(mut app.state, view, call)`. The generated dispatcher checks the request and serializes the result. The application handler owns permissions and business rules.
5. When the native count changes, send `api.emit_counter_changed(view, Count { count: app.state.count })` and invalidate the native UI. The send result reports acceptance by the host. For delivery confirmation, send an explicit acknowledgement from the page.

The [implementation](../pkg/dracula_web/app.blood) caps a document fragment at 512 KiB, each UTF-8 message at 64 KiB and the incoming queue at 32 messages per view. The [page client](../pkg/dracula_web/runtime.blood) allows 32 pending calls and rejects after 30 seconds without a response. Each call carries its own opaque ID. Avoid routing high-frequency updates through one request per frame.

## Share types between Blood and TypeScript

In the generated project, **edit two input files**. Define the wire fields in [`app/contract.blood`](../examples/bridge/contract.blood). In the framework checkout the example uses `namespace bridge` and keeps these files next to its package manifest.

```blood
namespace app

@derive(Copy, std.Json)
struct Change { delta: i64 }

@derive(Copy, std.Json)
struct Count { count: i64 }
```

List the operations that the page may use in [`dracula.bridge.json`](../examples/bridge/dracula.bridge.json). The state stays on the native side. Only the named input, output and event records cross the bridge.

```json
{
  "version": 2,
  "state": "Model",
  "calls": {
    "counter.add": { "handler": "increment", "input": "Change", "output": "Count" }
  },
  "events": { "counter.changed": "Count" }
}
```

Implement the method in `app/main.blood`. The compiler checks the handler's arguments and return type when it checks the generated dispatcher. The example uses a zero delta to read the initial value.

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

Keep `contract.blood` limited to the namespace, line comments and `@derive(std.Json)` records. `Copy` is optional for eligible records. Use PascalCase names and keep methods, defaults and other declarations outside the file. The generator rejects recursive records and directly nested options. It allows 64 KiB of contract source, 128 records, 64 fields per record, 16 levels of type nesting and 256 calls and events combined.

### Existing clients

Version 1 still generates a TypeScript client on request from flat JSON declarations with required string, finite number and boolean fields. Its build does not require a generated dispatcher. For manual dispatch, match `call.name`, decode `call.input<T>()`, validate the payload, and use `view.reply`, `view.reject` and `view.emit`. Return a JSON object for each successful request.

## Check the integration

From the framework root with a populated Blood cache, PowerShell 7, Node and the development dependencies in `web/docs` installed, run the following in a logged-in desktop session.

```powershell
./tools/web_add_tests.ps1 -Build
./tools/bindings_tests.ps1
./tools/bindings_contract_tests.ps1
./tools/bindings_client_tests.ps1
./tools/bindings_native_tests.ps1 -Build
./tools/bridge_watch_tests.ps1
./tools/bridge_smoke.ps1
```

The native test deliberately assigns the wrong return type and checks the compiler diagnostic. The watcher test edits both inputs, verifies recovery after invalid edits and checks for extra builds. The last test creates a disposable project, compiles the generated client, packages the app, verifies the archive and launches the extracted binary. It round-trips nested lists, Unicode and null values, bypasses the client to try malformed requests, and checks oversized replies, native events and a final acknowledgement. The [Windows](../tools/web_win_test.c) and [macOS](../tools/web_mac_test.m) harnesses cover host isolation, startup messages, size limits, queue order and view replacement. Their build commands are at the top of each file.
