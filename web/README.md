# Dracula in the browser

[Component gallery](https://sinhong2011.github.io/dracula/gallery/) · [繁體中文](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant) · [简体中文](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans) · [Live demo](https://sinhong2011.github.io/dracula/live/) · [Desktop gallery](../examples/gallery)

The **[component gallery](https://sinhong2011.github.io/dracula/gallery/)** runs 48 interactive Blood examples in WebAssembly. [Set a reminder](https://sinhong2011.github.io/dracula/gallery/#time-picker), [choose a text size](https://sinhong2011.github.io/dracula/gallery/#listbox), [compare file types](https://sinhong2011.github.io/dracula/gallery/#donut-chart) or [explore project activity](https://sinhong2011.github.io/dracula/gallery/#heatmap). Each page offers a resizable preview, a Blood snippet, parameter descriptions and a link to the implementation. Choose English, Traditional Chinese or Simplified Chinese in the toolbar.

The **[live demo](https://sinhong2011.github.io/dracula/live/)** combines several controls in one [Blood view](app/main.blood). Drag the slider to update the progress ring, then switch languages and themes. The value stays in place. You can also focus the slider and press Home, End or an arrow key.

## Documentation for coding assistants

Share the index in [English](https://sinhong2011.github.io/dracula/llms.txt), [繁體中文](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt) or [简体中文](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt) for selective retrieval or the [full English guide](https://sinhong2011.github.io/dracula/llms-full.txt) for offline use. Each component has its own static URL, for example [Pagination](https://sinhong2011.github.io/dracula/reference/pagination.md). **Copy for AI** includes the active language, usage notes, release availability, signature, parameter descriptions, code and source links. Copying uses the local clipboard.

The gallery reads the same [JSON catalog](../docs/gallery/catalog.json) as external tools. Read `locales` to index the translated arrays in `items`. The `mainOnly` flag distinguishes examples that require a checkout from those available in `release`. Use `markdownByLocale[locale]` for localized Markdown, `markdown` for the default English version and `preview` for the interactive example. A client can retrieve a single reference without running JavaScript or WebAssembly.

```sh
curl -fsSL https://sinhong2011.github.io/dracula/reference/pagination.md
```

## Preview locally

Both pages include compiled modules. Run the following command from the repository root and open the [local gallery](http://127.0.0.1:8080/gallery/#button) or [local demo](http://127.0.0.1:8080/live/).

```sh
python -m http.server 8080 --bind 127.0.0.1 --directory docs
```

## Preview motion

The toolbar above each example follows the system motion preference in **Auto**.
Use **0.5×** to inspect the [tab underline](https://sinhong2011.github.io/dracula/gallery/#tabs)
or [accordion](https://sinhong2011.github.io/dracula/gallery/#accordion) in slow motion.
The slower clock also extends timed previews such as toasts. **Off** skips animation.
The browser remembers the choice. When the system requests reduced motion, Auto
keeps gentle fades and skips movement, and half speed is unavailable.

For custom Blood controls on `main`, pass a stable key and a target of type `f32`
to `dracula.animated_value(mut v, "fill", target, .Pane)`. Use its return value
directly when drawing. If you supply an animated value to `progress` or
`progress_ring`, pass `true` for the final `live` parameter to avoid easing twice.
Use the same option when a user drags a slider.

## Edit and rebuild

The [gallery views](gallery/app) and the demo share [Dracula’s core package](../pkg/dracula), the [dependency lockfile](package.lock) and a [Blood bridge](app/bridge.blood). The bridge gives each window its own `ui.web.Surface`. JavaScript forwards input, draws frames on Canvas 2D and mirrors controls into the accessibility tree.

Run the commands below from the repository root. For WebAssembly builds, install [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26), LLVM with Clang and `wasm-ld`, and PowerShell 7. Place the tools on `PATH` or set `BLOOD_EXE` and `BLOOD_WASM_LD` to their executable paths.

| When you edit | Run | Output |
| --- | --- | --- |
| [Demo](app/main.blood) | `pwsh -NoProfile -File ./web/build.ps1` | `docs/live/surface.wasm` |
| [Gallery examples](gallery/app) | `pwsh -NoProfile -File ./web/build.ps1 -Gallery` | `docs/gallery/components.wasm` |
| [Catalog](gallery/catalog.py), desktop snippets, API, CLI help or setup instructions | `python web/gallery/catalog.py` | [JSON](../docs/gallery/catalog.json), [index](../docs/llms.txt), [full text](../docs/llms-full.txt) and [Markdown references](../docs/reference) |

Rebuild both modules after changing shared Blood code. The build script stages an isolated workspace, fetches the pinned dependencies, runs `blood check --frozen` and compiles a release module for `wasm32-unknown-unknown`. Add `-Offline` to either command when dependencies are cached.

The catalog generator uses Python 3.9+ and its standard library. It reads example names from [cards.blood](../examples/gallery/cards.blood), code snippets and shared usage hints from [inspector.blood](../examples/gallery/inspector.blood) and parameter types from the public Blood signatures. It also reads the setup instructions and counter from the root README, CLI-HELP.txt, the native model, VERSION and the workspace toolchain. Regenerate after changing any of these. Update GROUPS and MAIN_ONLY when adding or releasing components. Keep the entry order aligned with [select_example](gallery/app/main.blood), which maps each page to its preview.

## Check the published files

Use Node.js 22.7 or newer and Python 3.9 or newer. Run these checks after rebuilding.

```sh
node web/smoke.mjs
node web/gallery/smoke.mjs
python web/gallery/catalog.py --check
```

The [demo test](smoke.mjs) sends input through the browser adapter at four viewport widths. The [gallery test](gallery/smoke.mjs) checks all 48 examples at four sizes, including keyboard navigation, text input, selection, focus restoration and animation. It also compares all 144 Markdown pages with the catalog and checks the three indexes. Both run without browser or npm dependencies. The last command checks whether all generated references match their sources without rewriting any files.

The optional [Chrome test](gallery/focus_test.py) measures the vertical alignment of the English and Chinese button labels at six display scales. It also checks playback and real mouse, touch and keyboard events in light and dark themes. It starts a local server for `docs/` and uses an installed copy of Google Chrome.

```sh
python -m pip install playwright
python web/gallery/focus_test.py
```

## Attribution

The [browser runtime](../docs/live/blood) adapts [Blood ui.web v0.0.26](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/ui/web/js), © 2026 Anomaly, distributed under the [MIT License](../docs/live/blood/LICENSE). Dracula’s examples and gallery use [Dracula’s MIT License](../LICENSE). The [Ashlar UI button documentation](https://ashlarui.com/docs/button) inspired the gallery’s preview, code and API layout.
