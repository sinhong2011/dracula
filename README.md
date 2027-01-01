<h1 align="center">Dracula</h1>

<p align="center">Build native desktop apps for Windows, macOS and Linux with <a href="https://github.com/anomalyco/blood">Blood</a>.</p>
<p align="center"><strong>English</strong> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.zh-Hans.md">简体中文</a></p>

<p align="center">
  <a href="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml?query=branch%3Amain"><img src="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml/badge.svg?branch=main&amp;event=push" alt="Blood 0.0.30 checks and native tests on Windows x64 and macOS arm64"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/starter-en-dark.png">
    <img src="docs/images/starter-en-light.png" width="780" alt="The Dracula starter showing a task list, theme switch and three language options">
  </picture>
</p>

Dracula handles windows, input, transitions and clipboard feedback. You keep your app state in a `Model`, draw it with Blood’s `ui.View`, and handle messages in `update`. The [starter](examples/starter/main.blood) shows how those pieces fit together in a working task list.

[Documentation](https://sinhong2011.github.io/dracula/guide/) · [App showcase](https://sinhong2011.github.io/dracula/guide/showcase/) · [Live demo](https://sinhong2011.github.io/dracula/live/) · [Releases](https://github.com/sinhong2011/dracula/releases/tag/v0.5.0) · [Git dependency](docs/package.md) · [CLI commands](CLI-HELP.txt)

**[Try 52 WebAssembly examples](https://sinhong2011.github.io/dracula/gallery/)** in English, Traditional Chinese or Simplified Chinese. [Sort a data grid](https://sinhong2011.github.io/dracula/gallery/#data-grid), [set a reminder](https://sinhong2011.github.io/dracula/gallery/#time-picker) or [switch tabs](https://sinhong2011.github.io/dracula/gallery/#tabs) with the keyboard. Each example includes a Blood snippet to copy, API parameters and a source link. The v0.5.0 downloads include 16 examples. The web gallery and `main` include all 52.

Share the [documentation index](https://sinhong2011.github.io/dracula/llms.txt) or [full guide](https://sinhong2011.github.io/dracula/llms-full.txt) with a coding assistant. Choose **Copy for AI** on any component page for the example and API in your language. The [JSON catalog](https://sinhong2011.github.io/dracula/gallery/catalog.json) includes signatures, release availability and direct Markdown links in [English](https://sinhong2011.github.io/dracula/reference/tabs.md), [繁體中文](https://sinhong2011.github.io/dracula/reference/zh-Hant/tabs.md) and [简体中文](https://sinhong2011.github.io/dracula/reference/zh-Hans/tabs.md).

Download the native gallery for [Windows x64](https://github.com/sinhong2011/dracula/releases/download/v0.5.0/gallery-0.1.0-windows-x64.zip) or [macOS arm64](https://github.com/sinhong2011/dracula/releases/download/v0.5.0/gallery-0.1.0-macos-arm64.zip) to try the examples without a compiler.

[Try visual replies](https://sinhong2011.github.io/dracula/replies/) · On `main`, mix a local HTML chart with native controls from OpenUI Lang or ChatKit widget JSON in one conversation. See the [integration guide](docs/genui.md) and [desktop example](examples/hybrid).

[Replay OpenAI events](https://sinhong2011.github.io/dracula/replies/#sse) from a local SSE file or [connect a live stream](docs/genui.md#stream-openai-events). Desktop and WebAssembly share the same decoder for Responses and Chat Completions.

## Install the CLI

Build the native CLI from `main` with [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) and Git on PATH. Blood handles project creation, live rebuilds, packaging and updates. You don’t need PowerShell or Go.

| Platform | Native build tools |
| --- | --- |
| Windows x64 | Visual Studio C++ x64 Build Tools, Windows SDK, LLVM Clang and `lld-link` |
| macOS (Apple silicon) | Xcode Command Line Tools |
| [Linux x64](docs/linux.md) | Clang 19+, wgpu-native 29, Vulkan and the desktop development libraries |

Start in the directory where you keep your projects. On Windows, use the **x64 Native Tools Command Prompt for VS**.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
cd cli
```

**Windows x64**

```bat
blood build dracula_cli.main --release --frozen -o ..\dracula.exe
..\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI"
set "PATH=%LOCALAPPDATA%\DraculaCLI\bin;%PATH%"
cd ..\..
```

**macOS · Linux**

```sh
blood build dracula_cli.main --release --frozen -o ../dracula
../dracula install --prefix "$HOME/.local/opt/dracula"
export PATH="$HOME/.local/opt/dracula/bin:$PATH"
cd ../..
```

Choose a new directory for `--prefix`. The PATH change lasts for this terminal session. To keep it, add the installed `bin` directory to your user PATH or shell profile. See the [build and upgrade guide](docs/blood-0.0.30.md).

Maintaining an older app? The [v0.5.0 release](https://github.com/sinhong2011/dracula/releases/tag/v0.5.0) uses Blood 0.0.26 and has a separate installation procedure.

## Create an app

```sh
dracula doctor
dracula new MyNotes --template minimal
cd MyNotes
dracula dev
```

Use a new directory. Edit `app/main.blood` and save to rebuild. A successful build restarts your app. If compilation fails, your last working window stays open. Use `--offline` with a warm cache to skip fetching.

New projects include the [Dracula Skill](.agents/skills/dracula/SKILL.md) and `llms.txt`. In an existing Blood workspace, run `dracula skills install` to add missing files and preserve local edits. Inspect the instructions with `dracula docs --skill` or read the offline reference with `dracula docs --full`.

Choose a [template](https://sinhong2011.github.io/dracula/#templates) with `--template`. The default is `starter`. Add `--run` to launch once after creation.

[minimal](examples/minimal/main.blood) · [starter](examples/starter/main.blood) · [sidebar](examples/sidebar/main.blood) · [dashboard](examples/dashboard/main.blood) · [multi-window](examples/multi_window/main.blood) · [tray](examples/traydemo/main.blood)

On `main`, run `dracula new Replies --template hybrid --run` to mix a [script-disabled chart with native controls](docs/genui.md#run-the-example). Choose **Compare with last week** to replace five daily bars with two weekly totals. See [Linux WebKitGTK setup](docs/linux.md#run-webui-in-a-gtk-window) for both web templates.

Use `--template bridge` for [a native window with an interactive WebView](docs/bridge.md). The [counter](examples/bridge/main.blood) calls Blood from a bundled page and receives native state changes. Try **Auto +5** and **Stop** to see [a cancellable stream](docs/bridge.md#stream-records-and-cancel-work). Keep AI replies in the script-disabled preview.

For a [TypeScript frontend](docs/typescript.md), install Node.js 20+ and run `dracula new Desk --template typescript --run`. The [entry module](examples/bridge/typescript/web/main.ts) imports CSS and uses the generated client. `dracula dev` refreshes the page as you edit imported files.

Use `--template services` on `main` to [monitor a file](docs/services.md). The native window and the page show the same change count. Only the native app can choose the file or use the tray.

On `main`, try `dracula new Notes --template sqlite --run` for [local notes](docs/sqlite.md). Save a note in the native editor, archive it in the WebView and reopen the app to restore it.

Use `--template extensions` on `main` for a [writing desk with a signed word counter](docs/extensions.md). Remove the tool, edit the draft and restore it without restarting the app.

Use `--template embed` on `main` to [mount two Blood views](docs/embedding.md) in an existing Win32, AppKit or GTK 4 window. Resize either view, change its theme and read its events from the native toolbar.

The [system font guide](docs/system-fonts.md) shows how to switch between English, Traditional Chinese and Simplified Chinese per view.

The [native update window](docs/update-client.md) in `--template updates` on `main` shows signed release notes and lets users skip a version or set a reminder. [Test an upgrade and rollback locally](docs/updates.md#try-it-without-publishing).

Keep `dracula.lock` and `package.lock` in version control. For an app you already have, see the [integration guide](docs/adoption.en.md).

<details>
<summary>Run the starter directly from source</summary>

In the directory you cloned earlier, run these commands.

```sh
dracula doctor
dracula fetch
dracula run
```

The starter opens in Traditional Chinese. Choose **EN** in the sidebar, type a task, then switch languages again. The labels change and your draft stays intact. Tasks last for the current session.

</details>

## Explore and ship

![Dracula Gallery](docs/images/gallery.png)

| Command | Result |
| --- | --- |
| `dracula gallery` | Open the [gallery](examples/gallery) and copy editable examples. |
| `dracula add i18n` | Create a translation helper and test in `app/translations.blood`. |
| `dracula add web` · `main` | Add the optional `dracula.web` package to a managed project. |
| `dracula add watch` · `main` | Add the [file watcher](docs/services.md) for an app-selected local path. |
| `dracula add sqlite` · `main` | Add [SQLite](docs/sqlite.md) for native queries and transactions. WebUI is optional. |
| `dracula extensions pack` · `main` | Sign a [runtime extension](docs/extensions.md#sign-your-own-tool) for a trusted WebView. |
| `dracula embed [--release]` · `main` | Build a [shared library and C SDK](docs/embedding.md) for Windows x64, Apple silicon or Linux x64. |
| `dracula bindings [--check]` · `main` | Generate the [Blood dispatcher and TypeScript client](docs/bridge.md#share-types-between-blood-and-typescript) from Blood records and a list of public methods and events, or check both for drift. |
| `dracula assets [--check]` · `main` | Embed [HTML, CSS, scripts and images](docs/bridge.md#bundle-web-files) for offline use. In the bridge template, `dracula dev` refreshes the page without restarting Blood. |
| `dracula add tray` | Install the tray package for Windows or the macOS menu bar (macOS requires main). Connect it to your event loop as in the [tray example](examples/traydemo/main.blood). |
| `dracula update` | Sync managed packages from your installed kit. Reinstall the CLI to get a newer kit. |
| `dracula package` | Write a release ZIP or Linux tarball and its SHA-256 checksum under `dist/`. |
| `dracula package --installer` · `main` | Build a [per-user Windows setup or Mac disk image](docs/signing.md#build-an-installer) or a [Debian package](docs/linux.md#package-and-install). |
| `dracula package --updates` · `main` | Bundle the optional helper and create a [signed update feed](docs/updates.md) for the app. |
| `dracula package --sign` · `main` | [Sign the app and any installer](docs/signing.md) with your identity. On macOS, `--notarize` also submits them to Apple. |

Packages include your executable and the Dracula notice. Windows builds are unsigned. macOS builds include an ad hoc signed `.app`. Supply your own additional resources, distribution signatures and notarization.

## A window in Blood

This counter sends `Msg.Add` when you click the button. The handler increments the count and the next draw displays it.

```blood
namespace app

@derive(Copy) enum Msg { Add }
@derive(Copy) struct Model { count: u64 = 0 }

fn draw(app: dracula.App<Model>, mut v: ui.View<Msg>) {
    let p = dracula.palette(app.dark)
    let bg = v.style(ui.Style { bg: .Some(p.canvas) })
    v.col("root", ui.Box { h: .Fill, gap: 12.0, pad: ui.Insets.all(24.0), style: bg }) { mut v =>
        dracula.label(mut v, p, "count", "Count ${app.state.count}", .Title)
        dracula.action(mut v, p, "add", "Add one", .Primary, Msg.Add)
    }
}

fn update(mut app: dracula.App<Model>, move msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg { .Add => app.state.count += 1 }
}

pub fn main() -> u8 {
    provide { ui.WindowHost } {
        dracula.run(dracula.Window { title: "Counter", width: 640.0, height: 420.0 },
            dracula.App.new(Model {}), draw, update)
    }
}
```

To try the counter, replace `app/main.blood` in a new project and update the task-specific tests in `app/main_tests.blood`.

## App showcase

See how [MimoTrip](https://sinhong2011.github.io/dracula/guide/showcase/#mimotrip) draws traffic charts and pages through requests on Windows, macOS and Linux. Its Rust engine handles routing.

[AshlarDisplay](https://sinhong2011.github.io/dracula/guide/showcase/#ashlardisplay) uses Dracula for brightness and volume sliders, transitions and translations in the window and tray. The app’s Windows process controls the hardware. [Download v0.7.5](https://github.com/sinhong2011/ashlardisplay/releases/tag/v0.7.5).

## Choose a starting point

| If you need… | Start with |
| --- | --- |
| A window with text input, keyboard shortcuts and themes | [Task list](examples/starter/main.blood) · [Interaction tests](examples/starter/main_tests.blood) |
| A main window with a floating panel | [Multi-window example](pkg/dracula/windows_tests.blood) |
| Control over event ordering or a native host loop | [Pump](pkg/dracula/pump.blood) · [Event tests](pkg/dracula/pump_tests.blood) |
| Transitions, sliders or charts | [Motion](pkg/dracula/motion.blood) · [Controls](pkg/dracula/adjust.blood) · [Charts](pkg/dracula/charts.blood) |
| English, Traditional Chinese and Simplified Chinese | [Locale and formatting](pkg/dracula/i18n.blood) · [Translation tests](pkg/dracula/i18n_tests.blood) |
| Localized menus for Windows and macOS (main) | [Tray demo](examples/traydemo/main.blood) · Run `dracula run --tray` in the checkout |

## Build and inspect

Use these commands from the checkout or a generated project.

| Command | Result |
| --- | --- |
| `dracula build --release` | Writes an optimized executable to `dist/`. |
| `dracula build --watch --profile` | Rebuilds on save and reports compiler timings and cache hits. Restart the app yourself to run the new build. |
| `dracula cache stats` | Shows workspace and shared cache usage separately. |
| `dracula cache clean --dry-run` | Estimates how much space this workspace could free. |
| `dracula ui-review capture` | [Review desktop windows, tray menus, headless Blood, WebUI and motion offline](docs/ui-review.md) (main). |
| `dracula ui-review interact` | [Check tray hide, restore and quit](docs/ui-review.md#verify-tray-interactions) on Windows and macOS (main). |
| `dracula ui-review journey` | [Run native and WebUI scenarios](docs/ui-review.md#run-a-journey) with fixtures, restart checks and per-step screenshots (main). |
| `dracula ui-review journey --config icons` | [Check 45 font-independent icons](docs/ui-review.md#check-for-blank-or-repeated-icons) for blank or repeated shapes in both themes (main). |

From the original checkout, run `dracula sync ../MyNotes` to update the framework packages. Sync checks for local edits first and leaves your app, scripts and Blood lockfile in place.

<details>
<summary>Verify the framework or render a preview</summary>

```sh
dracula check
dracula lint
dracula test
dracula preview
blood run tools/ci.blood -- --release
```

Run these in the Dracula checkout. The preview renders the starter offscreen to `dist/starter.png`. The local release check tests packaging, installs a temporary copy of the CLI, and verifies updates without publishing.

</details>

---

[Integration guide](docs/adoption.en.md) · [繁體中文開發指南](docs/guide.zh-Hant.md) · [Core package](pkg/dracula) · [Tray plugin](pkg/dracula_tray)

Dracula’s desktop API and CLI draw inspiration from [MyGo](https://github.com/egoist/mygo) and [Native Shell](https://github.com/longbridge/nsh).
See the [capability comparison and test coverage](docs/framework-comparison.md).

## License

Dracula is licensed under the [MIT License](LICENSE). The CLI includes a copy in each Dracula package and leaves your app’s own license untouched.
