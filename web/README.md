# Dracula in the browser

[Component gallery](https://sinhong2011.github.io/dracula/gallery/) · [繁體中文](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant) · [简体中文](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans) · [Live demo](https://sinhong2011.github.io/dracula/live/) · [Desktop gallery](../examples/gallery)

The **[component gallery](https://sinhong2011.github.io/dracula/gallery/)** runs 18 interactive Blood examples in WebAssembly. Choose a language in the [Menu](https://sinhong2011.github.io/dracula/gallery/#menu), hover over Storage to see the [tooltip](https://sinhong2011.github.io/dracula/gallery/#tooltip), change the [chart range](https://sinhong2011.github.io/dracula/gallery/#sparkline), open a [dialog](https://sinhong2011.github.io/dracula/gallery/#dialog) or replay a [pane transition](https://sinhong2011.github.io/dracula/gallery/#pane). Each page offers a resizable preview, a Blood snippet, parameter descriptions and a link to the implementation. Choose English, Traditional Chinese or Simplified Chinese in the toolbar.

The **[live demo](https://sinhong2011.github.io/dracula/live/)** combines several controls in one [Blood view](app/main.blood). Drag the slider to update the progress ring, then switch languages and themes. The value stays in place. You can also focus the slider and press Home, End or an arrow key.

## Preview locally

Both pages include compiled modules. Run the following command from the repository root and open the [local gallery](http://127.0.0.1:8080/gallery/#button) or [local demo](http://127.0.0.1:8080/live/).

```sh
python -m http.server 8080 --bind 127.0.0.1 --directory docs
```

## Edit and rebuild

The [gallery views](gallery/app) and the demo share [Dracula’s core package](../pkg/dracula), the [dependency lockfile](package.lock) and a [Blood bridge](app/bridge.blood). The bridge gives each window its own `ui.web.Surface`. JavaScript forwards input, draws frames on Canvas 2D and mirrors controls into the accessibility tree.

Run the commands below from the repository root. For WebAssembly builds, install [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26), LLVM with Clang and `wasm-ld`, and PowerShell 7. Place the tools on `PATH` or set `BLOOD_EXE` and `BLOOD_WASM_LD` to their executable paths.

| When you edit | Run | Output |
| --- | --- | --- |
| [Demo](app/main.blood) | `pwsh -NoProfile -File ./web/build.ps1` | `docs/live/surface.wasm` |
| [Gallery examples](gallery/app) | `pwsh -NoProfile -File ./web/build.ps1 -Gallery` | `docs/gallery/components.wasm` |
| [Gallery text and API notes](gallery/catalog.py) or desktop snippets | `python web/gallery/catalog.py` | [docs/gallery/catalog.js](../docs/gallery/catalog.js) |

Rebuild both modules after changing shared Blood code. The build script stages an isolated workspace, fetches the pinned dependencies, runs `blood check --frozen` and compiles a release module for `wasm32-unknown-unknown`. Add `-Offline` to either command when dependencies are cached.

The catalog generator uses Python 3 and its standard library. It reads example names from [cards.blood](../examples/gallery/cards.blood), code snippets from [inspector.blood](../examples/gallery/inspector.blood) and parameter types from the public Blood signatures. Regenerate the catalog after changing any of these. Keep the entry order aligned with [select_example](gallery/app/main.blood), which maps each page to its preview.

## Check the published files

Use Node.js 22.7 or newer and Python 3. Run these checks after rebuilding.

```sh
node web/smoke.mjs
node web/gallery/smoke.mjs
python web/gallery/catalog.py --check
```

The [demo test](smoke.mjs) sends input through the browser adapter at four viewport widths. The [gallery test](gallery/smoke.mjs) checks all 18 examples at three sizes, including keyboard menu navigation, tooltip dismissal, text input, dialog focus and transition replay. Both run without browser or npm dependencies. The last command checks whether the published catalog matches its sources without rewriting the file.

## Attribution

The [browser runtime](../docs/live/blood) adapts [Blood ui.web v0.0.26](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/ui/web/js), © 2026 Anomaly, distributed under the [MIT License](../docs/live/blood/LICENSE). Dracula’s examples and gallery use [Dracula’s MIT License](../LICENSE). The [Ashlar UI button documentation](https://ashlarui.com/docs/button) inspired the gallery’s preview, code and API layout.
