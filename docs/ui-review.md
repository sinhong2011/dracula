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
& $env:DRACULA_PYTHON -m pip install Pillow "playwright>=1.48"
& $env:DRACULA_PYTHON -m playwright install chromium
```

Pillow is needed for pixel comparison and Windows desktop capture. Web capture uses Playwright with installed Chrome first and Playwright Chromium as a fallback. Headless capture uses the project's Blood toolchain and the Python standard library. Normal app builds have no new Python requirements.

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
