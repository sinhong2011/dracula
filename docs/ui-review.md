# UI review with Dracula

Run the same interaction twice, check what changed and open a single HTML file to review the evidence. Each run keeps screenshots, motion samples and a JSON manifest. The workflow takes inspiration from [Zoes UI review](https://github.com/usezoes/zoes/tree/505a81c67837c748f95fa46def265ebe3fd6eb87/.ui-review).

## Try it in this checkout

Use PowerShell 7 and a checkout of [main](https://github.com/sinhong2011/dracula). The published 0.5.0 CLI predates these commands. Use `dracula` in place of `./dracula.ps1` if you built and installed a kit from main.

UI review needs Python 3.10 or later. The CLI checks `DRACULA_PYTHON`, then the virtual environment at `~/.dracula-review`, then Python on PATH. Run this setup once from PowerShell on Windows or macOS.

```powershell
$venv = Join-Path $HOME ".dracula-review"
if ($IsWindows) {
    python -m venv $venv
    $env:DRACULA_PYTHON = "$venv/Scripts/python.exe"
} else {
    python3 -m venv $venv
    $env:DRACULA_PYTHON = "$venv/bin/python"
}
& $env:DRACULA_PYTHON -m pip install Pillow "playwright>=1.48" PyYAML
& $env:DRACULA_PYTHON -m playwright install chromium
```

Pillow is needed for pixel comparison, visual region checks and Windows desktop capture. Web capture uses Playwright with installed Chrome first and Playwright Chromium as a fallback. Headless capture uses the project's Blood toolchain and the Python standard library. Only YAML scenarios require PyYAML. Normal app builds have no new Python requirements.

```powershell
# Capture the local WASM gallery, interactive replies and streaming states.
./dracula.ps1 ui-review capture
# Inspect the motion samples from that run without launching a browser.
./dracula.ps1 ui-review motion --run-id latest
# Capture fresh traces for one interaction with and without reduced motion.
./dracula.ps1 ui-review motion --screen 'sse-stop,sse-stop-reduced'
# Run Blood's headless previews after setting up the native toolchain.
./dracula.ps1 fetch
./dracula.ps1 ui-review capture --config native
# In a logged-in desktop session, launch the Starter and Tray examples.
./dracula.ps1 ui-review capture --config desktop
# Exercise the Tray app and inspect the outcome of each action.
./dracula.ps1 ui-review interact
```

Open the printed `index.html` in a browser. Its screenshots and graphs work offline. The report can contain private UI content or diagnostic messages. Inspect it before sharing. Run only trusted projects, as capture runs page code or compiles and executes the selected Blood entry.

## Run a journey

A journey tests a sequence of actions against a known starting state. Use the same [create-task scenario](https://github.com/sinhong2011/dracula/blob/main/.ui-review/scenarios/create-task.yaml) with a headless Blood app or a local WebUI. Both need to show the new task again after a restart.

```powershell
./dracula.ps1 ui-review journey
./dracula.ps1 ui-review journey --config web-journeys
./dracula.ps1 ui-review journey --config reply-journeys
# Limit the native run to one case and save its ID.
$run = ./dracula.ps1 ui-review journey --scenario create-task --json | ConvertFrom-Json
./dracula.ps1 ui-review report --run-id $run.id
```

```yaml
name: create-task
fixture: empty
steps:
  - click: new-task
  - type: "完成 Dracula 開發"
  - press: Enter
  - expect: task-created
  - screenshot: after-create
  - restart: true
  - expect: task-persisted
```

The report starts on the first failure when one occurs. Select any step or use the arrow keys to inspect its result. Compare the previous state with the current one at the same zoom. The initial capture and each completed action get a PNG. `screenshot` adds a named checkpoint. A failure stops that scenario and leaves later steps marked `skipped`. Other selected scenarios still run.

Use `--json` for automation. Read `screens[].steps[]` for the argument, status, observation, expected value, optional elapsed milliseconds and image digest. Exit code 1 signals a failed run, including a missing or changed screenshot when rebuilding a report. Exit code 2 indicates a CLI or configuration error. The manifest and PNGs stay together in `dist/ui-review/<id>/`. Rebuilding checks image hashes against the local manifest. Keep a trusted copy of that manifest if provenance matters. Journey runs are separate from `compare` and `motion` captures.

### Connect a project

Create `.ui-review/journeys.json` in the project. Each screen uses one external `scenario` under `.ui-review/scenarios/` or an inline `journey` array. External scenarios accept YAML or JSON and contain the fixture name and 1–100 steps. If you specify `name`, it must match the screen. For inline journeys, put `fixture` beside `journey`. Only named fixtures in this config are available. An omitted fixture starts with no seed data.

```json
{
  "version": 1,
  "target": {"kind": "native"},
  "fixtures": {"empty": {"files": {"tasks.txt": ""}}},
  "screens": {
    "create-task": {
      "entry": "journey_demo.main",
      "scenario": "scenarios/create-task.yaml",
      "files": ["examples/journey_demo/**"]
    }
  }
}
```

Select by name with `--scenario` or `--screen`. Use `--changed` or `--since REV` to select by source paths. Changes to a referenced scenario select that screen automatically. Use `--project DIR` for another trusted checkout. The command compiles or runs the configured app with your account's permissions. Keep secrets and production paths out of fixtures, actions and reports.

| Target | Setup and behavior |
| --- | --- |
| [Native](https://github.com/sinhong2011/dracula/blob/main/.ui-review/journeys.json) | Map stable control names and model checks in a [Blood test entry](https://github.com/sinhong2011/dracula/tree/main/examples/journey_demo). Each scenario gets a new working directory. Seed UTF-8 data files once with plain `.txt`, `.json` or `.csv` names. `restart` launches a fresh process in the same directory. The harness must use that directory for app data. |
| [WebUI](https://github.com/sinhong2011/dracula/blob/main/.ui-review/web-journeys.json) | Set a local static `target.root` and a screen `route`. Use `selectors` and `assertions` for aliases. Optional screen `steps` run once before the initial capture. Each scenario has its own browser context. `restart` opens a new context with the previous cookies and local storage. Session storage and in-memory variables are discarded. |
| [WASM replies](https://github.com/sinhong2011/dracula/blob/main/.ui-review/reply-journeys.json) | For an accessible overlay inside an iframe, use `{"click":{"frame":"#card","selector":"#access button","canvas":true}}`. This clicks the center of the corresponding canvas control. The example opens a follow-up card, closes it and verifies that the original action remains available. |

**Native checks.** Native click, type, press, scroll and expect arguments are single-line strings interpreted by your adapter. The [task example](https://github.com/sinhong2011/dracula/blob/main/examples/journey_demo/README.md) uses `scroll: list:120` and `expect: done=1`. To inspect persisted data independently, add `{"expect":{"file":"tasks.txt","contains":"完成 Dracula 開發"}}` at the end or just before a restart. `equals` compares the complete UTF-8 content. This host check uses the last rendered frame at process exit.

**Web checks.** Use a CSS selector or alias for `click`. A bare `type` inserts text into the focused editor. Use `{"type":{"selector":"#title","text":"Plan"}}` to replace its value. `press` takes a key name. `scroll` accepts a selector or vertical pixel count. `wait` accepts a selector or milliseconds. For `expect`, use a named assertion, a selector, or one of these objects.

```jsonl
{"selector":"li","count":1,"text":"Plan","visible":true,"timeout":3000}
{"selector":"#title","value":""}
{"selector":"#loading","state":"detached"}
{"storage":"draft","value":null}
```

The default assertion timeout is 3 seconds. Text matches trimmed text content. A storage value of `null` checks for a missing key. Set `fixture.storage` to an object of string values. In `fixture.responses`, map local fetch or XHR paths to JSON data or to `{"status":503,"json":{}}`, `{"loading":true}` or `{"offline":true}`. Wrap a literal response that resembles a control object in `{"json":...}`. The browser blocks remote requests. Only the designated endpoint is stalled or disconnected for loading and offline fixtures.

### Check for blank or repeated icons

The [native icon gallery](https://github.com/sinhong2011/dracula/tree/main/examples/icon_demo) displays 42 outline icons drawn by Blood. No icon font or bundled image is needed. From the checkout, run `./dracula.ps1 ui-review journey --config icons` to check each symbol at 16 and 28 points in light and dark modes. See the [complete configuration](https://github.com/sinhong2011/dracula/blob/main/.ui-review/icons.json).

![Native outline icons with the size and theme selectors](images/icons.png)

Use `dracula.icon` in a Blood view. The optional inset adds space on each side. The example below keeps both icons centered in 24-point slots. Provide an accessible name on the enclosing control, since the icon is decorative.

```blood
dracula.icon(mut v, "settings", .Gear, 16.0, p.ink, 4.0)
dracula.icon(mut v, "display", .Monitor, 24.0, p.accent)
```

A click can succeed even when a missing font turns several icons into the same question mark. Add `visualChecks` to a native or WebUI journey screen to test the actual rendered pixels. Use equally sized boxes that enclose different icons and leave the corners clear of nearby text and borders.

```json
{
  "viewport": [640, 460],
  "visualChecks": [
    {
      "name": "Navigation icons",
      "at": "initial",
      "regions": [[24, 20, 20, 20], [24, 62, 20, 20], [24, 104, 20, 20]],
      "minContrast": 0.10,
      "minDifference": 0.05
    }
  ]
}
```

Each region is `[x, y, width, height]` from the top left. Use `"initial"` for the opening frame or a step number starting at 1. A screen-level `viewport` maps logical coordinates to screenshot pixels on high-density displays. With no screen-level viewport the regions use raw pixels.

- `minContrast` defaults to 0.10. Each crop must have at least that much grayscale range on a scale of 0 to 1. Use a single region to check only contrast.
- `minDifference` defaults to 0.05. Every pair of crops must be sufficiently different after normalizing brightness and polarity. Choose a lower threshold for similar shapes such as Refresh and Sync. Each rule accepts 1–64 regions. The gallery measures all 861 pairs in each state.
- Visual checks measure separation and contrast. They cannot tell whether an icon has the intended meaning. For exact appearance, also use pixel comparison with an approved capture.

A visual failure sets the run's exit code to 1. Later actions still run, so you can inspect how the UI changes. Open the offline report, select the flagged frame and toggle **Highlight regions** to locate the numbered crops. The JSON results in `screens[].visualChecks` include the lowest contrast, or the closest pair when the contrast check passed. Skipped frames provide no visual evidence.

## Compare a change

Run from your project or add `--project PATH`. Keep the run IDs when switching between targets. `latest` always means the newest run in the project, including partial captures.

```powershell
$before = ./dracula.ps1 ui-review capture --screen mixed-return --json | ConvertFrom-Json
# Edit the app and rebuild any generated web assets here.
$after = ./dracula.ps1 ui-review capture --screen mixed-return --json | ConvertFrom-Json
./dracula.ps1 ui-review compare --run-id $after.id --baseline $before.id
```

For an ongoing regression check, inspect a good capture first. Approve only the intended run and screens.

```powershell
./dracula.ps1 ui-review compare --accept --run-id $before.id --screen mixed-return
./dracula.ps1 ui-review compare --run-id $after.id
./dracula.ps1 ui-review report --run-id $after.id
```

- `capture` creates `dist/ui-review/<id>/` with PNGs, `manifest.json` and `index.html`. `motion` without a run ID captures only screens with traces.
- `compare` adds baseline and highlighted difference images to the run. Missing references, different dimensions, a changed scenario or modified screenshot fail the check. Keep the browser version, fonts, OS and architecture consistent.
- Only `compare --accept` replaces approved PNGs and provenance in `.ui-review/baselines/<platform>/<config>/`. Approval leaves the old verdict in place until another compare. Commit approved pairs intentionally. `--baseline ID` reads an independent run on the same platform without changing approved files.
- `report` rebuilds the HTML from saved evidence. It needs neither a browser nor the compiler.
- Use `--json` for automation. A run includes its commit, dirty flag, unmapped paths and each screen's status, reason, comparison and traces when available. Exit codes are `0` for success, `1` for a failed check and `2` for invalid arguments, setup or unusable input. A scoped comparison or saved motion check returns only the selected checks. The report retains all results.

## Set up a project

```powershell
./dracula.ps1 ui-review init --native
./dracula.ps1 ui-review init --web --config web
./dracula.ps1 ui-review capture --config web
```

`init` preserves an existing configuration. The default path is `.ui-review/config.json`. `--config web` selects `.ui-review/web.json`. Use distinct ASCII screen names with letters, numbers, underscores or hyphens, starting with a letter or number.

### WebUI and WASM

Build your static files before capture. A temporary loopback server serves the configured project directory. Each screen gets a fresh browser context with UTC, en-US and a scale factor of 1. External HTTP requests and WebSockets are blocked. Bundle fonts and use local fixtures for data.

```json
{
  "version": 1,
  "target": {"kind": "web", "root": "public"},
  "viewport": [1440, 900],
  "theme": "dark",
  "motion": "full",
  "blast_radius": ["src/theme/**"],
  "screens": {
    "dismiss": {
      "route": "index.html",
      "files": ["src/panel/**", "public/**"],
      "steps": [
        {"action": "wait", "selector": "#panel"},
        {"action": "click", "selector": "#close", "trace": {
          "name": "dismiss", "selector": "#panel", "expect": "exit", "duration": 450
        }}
      ]
    }
  }
}
```

Each screen can override `viewport`, `theme` (`dark` or `light`) and `motion` (`full` or `reduced`). See [the working scenarios](https://github.com/sinhong2011/dracula/blob/main/.ui-review/config.json).

| Action | Fields and behavior |
| --- | --- |
| `wait` | `selector` with optional `state` of `visible`, `hidden`, `attached` or `detached`. Use `ms` alone for a timed pause. |
| `click`, `press` | `selector`. Click the element or press its center coordinates for a WASM canvas overlay. |
| `fill`, `key` | Fill a `selector` with `value`, or send a `key` to the page or selected control. |
| `scroll` | Bring a `selector` into view. |
| `freeze`, `advance` | Pause JavaScript time, then advance it by `ms` to capture a repeatable loading state. |

Use `frame` with a selector to target controls inside an iframe. A `trace` on `click`, `press` or `key` always tracks the original element selected in the top document. Record with a running clock for 50–1500 ms. The default is 450 ms. Screenshots disable CSS animations after sampling.

### Native Blood

A new Starter app has `app.preview.main`, which writes `app.png`. For other apps, adapt [the headless preview](https://github.com/sinhong2011/dracula/blob/main/examples/starter/preview.blood) and set `entry` and `png` in [the native configuration](https://github.com/sinhong2011/dracula/blob/main/.ui-review/native.json). The entry must render the desired state into a PNG in its current working directory. The CLI builds with `--frozen --dev` and runs the executable in a temporary directory. Desktop windows and the system tray are outside the headless scene.

For motion, `traceFile` names an additional JSON file written by the preview. [The motion example](https://github.com/sinhong2011/dracula/blob/main/examples/motion_preview/main.blood) sends input and ticks the real Blood scene every 16 ms. Each trace has `name`, `expect` and `frames`. Frame rows contain elapsed milliseconds, height in pixels, opacity from 0 to 1, and an inert boolean. Native ticks measure animation state, independent of display refresh rate.

Both targets check dismissal from a visible element taller than 5 px to at most 5 px. `exit` requires an intermediate frame with both shrinking and fading, and inactive controls during dismissal. `instant` rejects intermediate motion. Use it to test reduced motion explicitly.

### Desktop windows and tray menus

Use a signed-in desktop session with the Blood toolchain. This mode launches each trusted entry in its own process. A window, system icon or menu can briefly appear. Use test data and an app that is safe to start and close. The process runs with your usual permissions and can access normal application data.

The checkout includes [three desktop scenarios](https://github.com/sinhong2011/dracula/blob/main/.ui-review/desktop.json). In a generated project, create a separate configuration once.

```powershell
./dracula.ps1 ui-review init --desktop --config desktop
./dracula.ps1 ui-review capture --config desktop
# In a Tray template, recheck just the popup.
./dracula.ps1 ui-review capture --config desktop --screen tray-menu
```

Use `target.kind` of `desktop`, an application `entry` such as `app.main` and a `surface` of `window` or `tray-menu`. Each screen can also declare `files`. Both adapters limit capture to the app that the CLI builds and starts. Keep baselines separate by platform, configuration and display settings.

| Host | Window | Tray menu |
| --- | --- | --- |
| Windows | Captures the first visible Blood window with PrintWindow. Compares the client area after two matching frames. Choose **With frame** to inspect the full window, including the focus-sensitive title bar. | Opens the app's own Dracula tray popup at a fixed anchor and captures that popup alone. |
| macOS | Saves the primary window's Blood-rendered content from a live, hidden AppKit window. The system title bar and separately hosted views are excluded. | Captures the open NSMenu content against its system background color. macOS blur and shadows are excluded. |

On macOS the CLI prepares a temporary copy of the local package sources and adds a one-shot capture to the Dracula runner. The original files stay untouched. Use a single-window `dracula.run` or `dracula.next` app with vendored Dracula sources. Custom runners, private windows, nested third-party packages and embedded WebViews are outside this adapter's scope. Use the WebUI configuration to review hosted HTML and the headless configuration for repeatable motion traces.

The [Tray template](https://github.com/sinhong2011/dracula/blob/main/examples/traydemo/main.blood) reopens the window on a primary click. Right-click the icon to show the localized menu. macOS also accepts Control-click. Keep the app event loop running after hiding the window and check that `dracula.tray.open` succeeded before hiding it.

### Verify tray interactions

Run `interact` from the checkout or a configured Tray project in an active desktop session. It launches a fresh copy of each selected app and exercises the window and tray controls. Use a trusted test project with disposable data. Keep the mouse and keyboard away from the test window and popup until it exits.

```powershell
# In a new Tray app, configure the screens once.
./dracula.ps1 ui-review init --desktop --config desktop
# Check the lifecycle and save an offline timeline.
./dracula.ps1 ui-review interact --screen tray-menu
# Reopen the evidence without launching the app again.
./dracula.ps1 ui-review report --run-id latest
```

The default configuration is `.ui-review/desktop.json` when present, otherwise `.ui-review/config.json`. Only desktop screens with `"surface": "tray-menu"` participate. Existing desktop scenarios need no new fields. Use `--config NAME`, `--project DIR`, `--screen NAME`, `--changed` or `--since REV` to narrow the run.

| Action | Required observation |
| --- | --- |
| `open` | A visible primary window appears. |
| `close` | The original window stays hidden for at least 100 ms while the app runs. |
| `icon` | The primary tray action restores the same window. |
| `close-again` | The original window hides again. |
| `menu-show` | The tray menu's Show command restores the same window. |
| `menu-quit` | The Quit command makes the process exit normally with code 0. |

Windows sends messages to the launched app's own windows and selects commands in its native popup. On macOS a temporary source copy links an AppKit observer that calls the status button and menu actions directly. Use a vendored, single-window `dracula.next` app like the Tray template. This checks the app's responses to commands. Use desktop capture to inspect labels and menu appearance separately.

Check `screens[].steps` in `--json` output for the action, expected and observed states, duration in milliseconds, status and any failure detail. The first failed step stops that scenario and later steps are skipped. Timings include observation and stability waits. Exit code 1 indicates a failed check, even when the CLI subsequently cleans up the process. A run with only skipped screens provides no coverage.

Interaction runs contain no screenshots and never update baselines. After an interaction run, pass a screenshot run ID to `compare --run-id ID`.

## Limit the work

- Use `--screen NAME` more than once or list names separated by commas. For `capture` or fresh `motion`, add `--changed` for differences from HEAD or `--since REV` for a Git commit. Both include staged, unstaged and untracked files.
- `files` selects affected screens. `blast_radius` and edits to the selected configuration affect all screens in scope. Patterns are case-sensitive and project-relative, with `/` separators and `*` matching across directories. Inspect `unmapped` and skipped screens before treating a partial run as coverage.
- The default requires identical pixels. `tolerance` ignores individual RGBA channel differences up to an integer from 0 to 255. `threshold` sets the allowed fraction of changed pixels from 0 to 1. This checkout's WebUI allows 0.005% for rounding noise and still reports the exact count. Native checks use zero tolerance.
