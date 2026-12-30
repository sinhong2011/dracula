# Render generated replies in Dracula

[Try a mixed reply in your browser](https://sinhong2011.github.io/dracula/replies/#mixed). Choose **Play stream** to replay a local example, then **Compare weeks** to see a follow-up card. **Copy AI prompt** copies the [format instructions](https://sinhong2011.github.io/dracula/replies/prompt.txt) for your own model. The playground sends no requests to an AI service.

## Stream one conversation turn

Feed UTF-8 message bytes to [ReplyStream](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/reply_stream.blood) after decoding any transport envelope. Plain text arrives progressively. A fenced block becomes available only when its closing line arrives. Write exactly three backticks at the start of a line, followed by a lowercase tag on opening and nothing on closing. For example, this message combines prose, an isolated graphic and a native button.

~~~~text
Two items are ready.

```html
<strong style="color:var(--chart-2)">2 / 3</strong>
```

```openui
root = Button("View remaining item", @ToAssistant("Which item is left?"))
```
~~~~

Use `html`, `openui` or `chatkit`. Unknown fenced languages stay plain text. Keep previews inert until the entire reply succeeds. Invalid data, cancellation and an incomplete final block clear the result. Remove any partial previews when this happens.

```blood
let stream = dracula.ReplyStream.new()
for chunk in chunks {
    if !stream.push(chunk) { return 1 }
    // Inspect stream.blocks() for read-only previews while receiving data.
}
if !stream.finish() { return 1 }
let blocks = dracula.ReplyStream.into_blocks(move stream)
```

Here `chunks` supplies byte slices. Keep a stream per message and call `stream.cancel()` if the turn is interrupted. Each block exposes `kind`, `text` and an optional parsed `ui`. Use `dracula.paragraph` for text, `dracula.web.Html.parse` for HTML and `dracula.generated` for the parsed native tree. The decoder accepts up to 1 MiB per turn and 64 blocks. The playground displays at most eight embedded previews per message.

### Stream OpenAI events

[Replay an SSE recording](https://sinhong2011.github.io/dracula/replies/#sse) with **OpenAI SSE**. Choose **Replay events** for the sample, paste the HTTP response body into the editor or select **Open file**. The page reads UTF-8 locally and simulates timing. It restores the final blank separator if copying trimmed it. Omit HTTP headers and credentials.

For a live connection, let your server make the request and forward the unbuffered `text/event-stream` response body. Keep API credentials on the server. Give each assistant turn a new decoder. Use `dracula.OpenAiStream` for the event bytes and `dracula.ReplyStream` if a client library already extracted the text.

```blood
let stream = dracula.OpenAiStream.new()
for chunk in chunks {
    if !stream.push(chunk) { return 1 }
    // Update inert previews from stream.blocks() and stream.pending_kind().
    if stream.completed() { break }
}
if !stream.finish() { return 1 }
let blocks = dracula.OpenAiStream.into_blocks(move stream)
```

| Stream | Text displayed | Successful end |
| --- | --- | --- |
| [Responses](https://developers.openai.com/api/reference/resources/responses/streaming-events) | `response.output_text.delta` | `response.completed` |
| [Chat Completions](https://developers.openai.com/api/reference/resources/chat/subresources/completions/streaming-events/) | Choice zero's `delta.content` | `finish_reason` of `stop`, then `data: [DONE]` |

`completed()` means the transport can stop reading. Call `finish()` to validate the final reply before enabling buttons. Truncated streams, refusal events, errors and incomplete blocks discard the previews. The decoder accepts 8 MiB of event bytes and 1 MiB of decoded text. It ignores reasoning and tool arguments. Supply the original SSE delimiters, including the blank line after the final event.

### Progressive rendering

While bytes arrive, append just the new text at the end of the current paragraph. After a complete opening fence, `stream.pending_kind()` reports `.Some(.Html)`, `.Some(.OpenUI)` or `.Some(.ChatKit)`. Reserve space at the next block index. The body stays private until the block closes. Replace that placeholder once and leave earlier previews mounted. Outside a recognized fence the result is `.None`.

Give each `dracula.generated` card a stable key for the life of the reply. Text, badges and progress bars enter in reading order on mount. Reusing the key keeps ordinary redraws and clicks from replaying the entrance. Use a fresh key for a new message. The layout and button hit areas stay fixed throughout. Reduced and Instant motion show the final state immediately.

### Browser integration

The [JavaScript adapter](https://github.com/sinhong2011/dracula/blob/main/docs/live/blood/stream.js) calls the same Blood decoder through WebAssembly. Use one `openReplyStream(bytes)` per response, passing the `ArrayBuffer` of `replies.wasm`, then push `Uint8Array` chunks. Read `blocks()` for ordered `{kind, text}` snapshots and call `close()` in a `finally` block. The [thread renderer](https://github.com/sinhong2011/dracula/blob/main/docs/replies/thread.js) accepts an async iterable of bytes and an abort signal.

In JavaScript, `reader.pendingKind()` returns `'html'`, `'openui'`, `'chatkit'` or `null`. The playground fades in new words and reserves space for the pending block. **Play stream** simulates chunk timing locally. For a real model, pass decoded message bytes to `renderBlocks` in arrival order. Leave `sequence` unset so the transport controls the pace.

To use the playground renderer, serve `docs/replies/` and `docs/live/blood/` from your app's origin and load the reply styles from `replies/replies.css`. Pass a fresh `<div class="message">` and the actual fetch response. In this example your app implements `POST /api/reply` and supplies the abort signal. Use the same signal for the request and the renderer.

```js
import { renderBlocks } from './replies/thread.js'

const bytes = await fetch('./replies/replies.wasm').then(r => r.arrayBuffer())

export async function showTurn(message, prompt, signal) {
  const response = await fetch('/api/reply', {
    method: 'POST', signal,
    headers: { 'Content-Type': 'application/json', Accept: 'text/event-stream' },
    body: JSON.stringify({ prompt })
  })
  await renderBlocks(message, response, {
    bytes, signal, title: 'Visual reply', lang: 'en',
    dark: matchMedia('(prefers-color-scheme: dark)').matches,
    onAction(event) {
      if (event.format === 'chatkit' && event.action === 'tasks.daily') {
        message.dispatchEvent(new Event('show-daily'))
      }
    }
  })
}
```

For your own renderer, iterate `readOpenAIResponse(bytes, response, { signal })` from `live/blood/stream.js`. Each snapshot carries `blocks`, `pendingKind` and `complete`. Only the final validated snapshot sets `complete` to true. On failure or cancellation, clear the partial UI. The adapter releases the response reader on completion, cancellation and early return.

For a native card, [start](https://github.com/sinhong2011/dracula/blob/main/docs/live/blood/host.js) accepts `onReplyHeight(height)` in CSS pixels and `onReplyAction({format, action, payload, index})`. Pass `true` as the fourth argument of `setReply(format, text, dark, compact)` to handle events outside the card. Treat all action data as untrusted. The playground implements only local comparisons and displays unrecognized events as text.

Parse a complete assistant reply into [native Dracula controls](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/genui.blood). The app supplies the model response, handles clicks and decides which actions to allow. An optional [HTML preview](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula_web/web.blood) can share the window with the controls.

## Run the example

Use a checkout of [main](https://github.com/sinhong2011/dracula/tree/main) with Blood 0.0.26. The [hybrid example](https://github.com/sinhong2011/dracula/blob/main/examples/hybrid/main.blood) uses two recorded replies. Choose **Compare with last week**, then **Show daily totals**. The chart and native summary change together. No API key is needed.

To verify the installed browser engine from a source checkout, run `./tools/hybrid_smoke.ps1` in a desktop session. It creates a disposable app, loads the daily, weekly and daily charts in sequence, and exits with an error if the preview is unavailable. The [Linux window test](../tools/linux_web_window_test.py) also clicks both native actions and checks the chart pixels.

To start your own project with the same layout, run `./dracula.ps1 new ../VisualReplies --template hybrid --run` in PowerShell 7 after preparing the desktop dependencies below.

On Windows x64, use PowerShell 7 in a Visual Studio x64 developer shell with LLVM available. The [optional SDK helper](https://github.com/sinhong2011/dracula/blob/main/tools/webview2.ps1) prepares the headers and stages the loader and notices next to the executable. Keep the [WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2/) installed on the machine running the preview.

```powershell
$env:BLOOD_CACHE_DIR = Join-Path $env:LOCALAPPDATA 'Dracula\cache\webview2'
./tools/webview2.ps1 -Destination (Join-Path $PWD 'bin')
blood build hybrid.main -o ./bin/hybrid.exe --frozen
./bin/hybrid.exe
```

On macOS, install Xcode Command Line Tools. The preview uses [WKWebView](https://developer.apple.com/documentation/webkit/wkwebview).

On Linux x64, [install GTK 4 and WebKitGTK 6.0](linux.md#run-webui-in-a-gtk-window). The HTML chart occupies a 250-point slot in the same window as the native question, summary and action. Run the example from the framework checkout on either platform.

```sh
blood run hybrid.main --frozen
```

![Linux hybrid reply with five HTML bars and a native Compare with last week button](images/hybrid-linux.png)

## Connect the controls

The following blocks form one Blood file using the [hybrid package dependencies](https://github.com/sinhong2011/dracula/blob/main/examples/hybrid/package.blood). For a fully native app, keep the core `dracula` package and omit `dracula.web`, the surface and the preview calls.

### Keep the parsed replies in your model

```blood
namespace hybrid

const OPEN: str = r#"root = Stack([summary, compare])
summary = TextContent("Thursday was your busiest day with 13 tasks.")
compare = Button("Compare with last week", @ToAssistant("Compare weeks"))"#

const WIDGET: str = r#"{"type":"Card","children":[
  {"type":"Title","value":"Up 20% from last week"},
  {"type":"Text","value":"You completed 8 more tasks this week."},
  {"type":"Button","label":"Show daily totals",
   "onClickAction":{"type":"tasks.daily","payload":{"days":5}}}
]}"#

struct Model {
    daily: dracula.GenUi
    weekly: dracula.GenUi
    compare: bool = false
    offline: bool = false
}

@derive(Copy)
enum Msg { Press(u64) }
```

### Render a reply and handle its buttons

`dracula.generated` emits an index into the current document's `nodes()` slice. Check the index against the same reply that produced the event. This app accepts two known operations and ignores everything else. Use a reply ID as well if messages can arrive after the document changes.

```blood
fn draw(app: dracula.App<Model>, mut v: ui.View<Msg>) {
    let p = dracula.palette(app.dark)
    let width = std.f32.max(1.0, v.width() - 40.0)
    v.col("reply", ui.Box { h: .Fill, pad: ui.Insets.all(20.0), gap: 12.0 }) { mut v =>
        if app.state.offline {
            dracula.label(mut v, p, "total", "48 tasks completed", .Heading)
        } else {
            v.surface("visual", 1u32, .Fill, .Fixed(100.0))
        }
        if app.state.compare {
            dracula.generated(mut v, p, "week", app.state.weekly, width) { i => Msg.Press(i) }
        } else {
            dracula.generated(mut v, p, "day", app.state.daily, width) { i => Msg.Press(i) }
        }
    }
}

fn update(mut app: dracula.App<Model>, move msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg {
        .Press(i) => {
            if app.state.compare {
                let nodes = app.state.weekly.nodes()
                if i < nodes.len && nodes[i].action == "tasks.daily" {
                    app.state.compare = false
                }
            } else {
                let nodes = app.state.daily.nodes()
                if i < nodes.len && nodes[i].action == "ToAssistant" && nodes[i].payload == "Compare weeks" {
                    app.state.compare = true
                }
            }
        }
    }
}
```

### Place an inline HTML preview

Parse once per completed block. Reserve a transparent slot during `draw`. After each `dracula.web.next`, call `sync` on the UI thread with the same slot ID. Omitting the slot hides its document. Declare cleanup in the order shown so the preview closes first.

```blood
pub fn main() -> u8 {
    let .Some(daily) = dracula.GenUi.parse(.OpenUI, OPEN) else { return 1 }
    let .Some(weekly) = dracula.GenUi.parse(.ChatKit, WIDGET) else { return 1 }
    let .Some(html) = dracula.web.Html.parse("<b>48 tasks completed</b><p>40 last week</p>") else { return 1 }
    provide { dracula.SystemFontHost, ui.WindowHost, dracula.web.Host } {
        let runner = dracula.web.open_runner<Msg>()
        defer dracula.web.close_runner(mut runner)
        let preview = dracula.web.Preview.new(1u32)
        defer preview.close()
        let options = dracula.Window { fonts: dracula.system_fonts(), title: "Task summary", idle_ms: 80 }
        let app = dracula.App.new(Model { daily: move daily, weekly: move weekly }, false)
        while dracula.web.next(mut runner, options, mut app, draw, update) catch {
            dracula.web.WindowFailed {} => return 2
        } {
            if preview.sync(mut runner, html) == .Unavailable && !app.state.offline {
                app.state.offline = true
                runner.invalidate_all()
                runner.wake_now()
            }
        }
        0u8
    }
}
```

Use `Html.parse(fragment, dark, lang)` with the same [locale](system-fonts.md#webui) as your native controls. `Html.parse` accepts 1–524,288 bytes and rejects embedded NUL bytes. The preview supports inline CSS and data images. Its policy disables scripts, remote resources and form submissions. Keep event handling in native controls. The example displays a native summary if the host reports `.Unavailable`, including Linux builds without WebKitGTK headers and Windows builds without WebView2 support.

On Linux the [WebKitGTK adapter](../pkg/dracula_web/web_linux.c) disables JavaScript and omits the native message handler for each `Preview`. When the app changes a slot between trusted application code and generated content, the adapter destroys the old WebView and creates a separate one. Keep model output in `Preview` even if another slot uses the [trusted bridge](bridge.md#choose-the-content-boundary).

## Style an HTML reply

Use a native `<progress value="48" max="60" aria-label="Tasks completed"></progress>` for a single value. Omit `value` for ongoing work with an unknown total. The preview supplies a rounded track and fill in both themes. Use `<details>` with a `<summary>` for a keyboard-accessible disclosure. Supporting engines fade its content on open and close, with a height transition when intrinsic size interpolation is available.

Headings, list items and table rows enter in sequence inside the preview. Mark a custom row with `data-dracula-motion="row"` and put `data-dracula-motion="bar"` on a chart fill to reveal it horizontally. Set the final width in the markup. These effects use CSS in both the browser sandbox and desktop WebView and honor `prefers-reduced-motion`.

```html
<div data-dracula-motion="row">
  8 of 10 tasks complete
  <div data-dracula-motion="bar" style="width:80%;height:8px;background:var(--chart-2)"></div>
</div>
```

Dracula embeds a small set of [Ashlar UI design tokens](https://github.com/ashlarjs/ashlar-ui/tree/main/packages/tokens) in each preview. The [CSS file](https://sinhong2011.github.io/dracula/live/blood/tokens.css) is shared with the playground. Call `dracula.web.Html.parse(fragment, true)` for dark mode. The default is light. The same CSS can be used in an existing WebUI by applying the `dark` class to its document element.

```html
<section style="background:var(--card);border:1px solid var(--border);
                border-radius:var(--radius-xl);padding:var(--spacing-group)">
  <strong>48 completed</strong>
  <p style="color:var(--muted-foreground)">8 more than last week</p>
  <div style="background:var(--fill-active);border-radius:var(--radius-sm)">
    <div style="width:80%;height:12px;background:var(--chart-2);border-radius:inherit"></div>
  </div>
</section>
```

For an AI prompt, request a single self-contained HTML fragment with inline CSS. Ask for `--foreground`, `--muted-foreground`, `--background`, `--border` and `--chart-1` through `--chart-6`. Use `details` and `summary` for disclosure. Put application commands in a separate structured reply. Route the content type explicitly and wait for a complete block before parsing.

The [browser adapter](https://github.com/sinhong2011/dracula/blob/main/docs/live/blood/html.js) renders a restricted set of HTML and SVG elements in a sandboxed iframe. It removes links, form controls, scripts and embedded pages. Use `await htmlReply(fragment, title, dark)` to get a frame, then append it to the message container. The [desktop reply preview](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula_web/web.blood) uses a local WebView with scripting and external navigation disabled. It has no JavaScript bridge or file access API. Use the separate [application bridge](bridge.md) only for code you bundle and control.

## Supported input

[GenUi.parse](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/genui.blood) accepts up to 32 KiB per document, 64 rendered nodes and eight levels including the root. Containers require at least one child. Incomplete documents and unknown component types return `.None`. Keep a text fallback while streaming.

| Format | Native mapping | Button data |
| --- | --- | --- |
| [OpenUI Lang syntax](https://www.openui.com/docs/openui-lang/syntax) · [parser](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/genui_openui.blood) | `Stack`, `Card`, `Buttons`, `TextContent`, `Button`. Dracula also accepts `Title`, `Caption`, `Badge`, `Divider()` and `Progress(0.65)` in the range 0–1. | `@ToAssistant("message")` gives action `ToAssistant` and decoded message text. |
| [ChatKit widgets](https://github.com/openai/chatkit-python/blob/main/chatkit/widgets.py) · [parser](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/genui_chatkit.blood) | `Card`, `Box` with `row` or `col`, `Row`, `Col`, `ListView` with `ListViewItem`, `Title`, `Text`, `Caption`, `Badge`, `Divider`, `Button`. | [onClickAction](https://github.com/openai/chatkit-python/blob/main/chatkit/actions.py) supplies `type` and the original JSON `payload`. A missing payload gives an empty string. Explicit JSON `null` gives the four characters `null`. |

OpenUI resolves forward references and nested calls from `root` or the first declaration. It rejects duplicate names, cycles, unused declarations and expanded text plus payloads over 32 KiB. ChatKit action names allow 1–64 ASCII letters, digits, underscores, periods or hyphens. Buttons without actions and disabled ChatKit buttons are inert.

Both parsers implement a display subset. Your app owns any model connection, message history, authorization and payload validation. Forms, model-defined functions, network queries and arbitrary code execution are outside this interface.
