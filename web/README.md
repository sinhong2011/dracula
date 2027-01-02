# Dracula in the browser

[Component gallery](https://sinhong2011.github.io/dracula/gallery/) · [繁體中文](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant) · [简体中文](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans) · [Live demo](https://sinhong2011.github.io/dracula/live/) · [Desktop gallery](../examples/gallery)

The **[component gallery](https://sinhong2011.github.io/dracula/gallery/)** runs 65 interactive Blood examples in WebAssembly. Of these, 52 run in the native gallery and 13 in [Daybook](../examples/daybook) with `dracula run --example daybook`. Run `blood run daybook.main` from the repository root. [Set a reminder](https://sinhong2011.github.io/dracula/gallery/#time-picker), [choose a text size](https://sinhong2011.github.io/dracula/gallery/#listbox), [compare file types](https://sinhong2011.github.io/dracula/gallery/#donut-chart) or [explore project activity](https://sinhong2011.github.io/dracula/gallery/#heatmap). Each page offers a resizable preview, a Blood snippet, parameter descriptions and a link to the implementation. Choose English, Traditional Chinese or Simplified Chinese in the toolbar.

The **[live demo](https://sinhong2011.github.io/dracula/live/)** combines several controls in one [Blood view](app/main.blood). Drag the slider to update the progress ring, then switch languages and themes. The value stays in place. You can also focus the slider and press Home, End or an arrow key.

The **[visual replies playground](https://sinhong2011.github.io/dracula/replies/)** lets you paste a self-contained HTML fragment, an OpenUI Lang response or a ChatKit widget. Use the theme button to check the [shared WebUI design tokens](../docs/live/blood/tokens.css) in light and dark mode.

The [OpenAI SSE tab](https://sinhong2011.github.io/dracula/replies/#sse) accepts pasted events and local UTF-8 recordings. To connect a real response, pass the fetch `Response` to [renderBlocks](../docs/replies/thread.js) or iterate `readOpenAIResponse` from the [stream adapter](../docs/live/blood/stream.js). The [integration guide](../docs/genui.md#stream-openai-events) shows both native and browser usage. The local browser test delays its HTTP completion event until it verifies that the preview is visible and its controls are inert.

## Documentation for coding assistants

Share the index in [English](https://sinhong2011.github.io/dracula/llms.txt), [繁體中文](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt) or [简体中文](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt) for selective retrieval or the [full English guide](https://sinhong2011.github.io/dracula/llms-full.txt) for offline use. Each component has its own static URL, for example [Pagination](https://sinhong2011.github.io/dracula/reference/pagination.md). **Copy for AI** includes the active language, usage notes, release availability, signature, parameter descriptions, code and source links. Copying uses the local clipboard.

The gallery reads the same [JSON catalog](../docs/gallery/catalog.json) as external tools. Read `locales` to index the translated arrays in `items`. The `mainOnly` flag distinguishes examples that require a checkout from those available in `release`. Use `markdownByLocale[locale]` for localized Markdown, `markdown` for the default English version and `preview` for the interactive example. A client can retrieve a single reference without running JavaScript or WebAssembly.

```sh
curl -fsSL https://sinhong2011.github.io/dracula/reference/pagination.md
```

## Build the documentation

The [guide](https://sinhong2011.github.io/dracula/guide/) runs on [QuartzDocs](https://github.com/ashlarjs/quartzdocs) and AshlarJS. Edit the three translations in [docs/content](docs/content). The [builder](docs/build.mjs) generates component pages from the gallery catalog and its Markdown references. Each preview uses the same Blood WASM module as the [standalone gallery](https://sinhong2011.github.io/dracula/gallery/). It follows the reader’s theme and language.

From the repository root, use Node.js 24, pnpm 11 and Python 3. The site builds a search index, Markdown pages, `llms.txt` and `llms-full.txt` for each language.

```sh
python web/gallery/catalog.py
pnpm --dir web/docs install --frozen-lockfile
pnpm --dir web/docs run build
pnpm --dir web/docs run typecheck
```

GitHub Pages serves `docs/` from `main`. Commit the generated `docs/guide/` and `docs/guide.md` with their sources. The build replaces these outputs after all three languages pass validation. Keep hand-written content in `web/docs/content/`. The build also regenerates the ignored `web/docs/src/routes/` tree.

## Preview locally

Run the following command from the repository root. The server mounts the site under the same path as GitHub Pages. Open the [guide](http://127.0.0.1:8080/dracula/guide/), [gallery](http://127.0.0.1:8080/dracula/gallery/#button), [live demo](http://127.0.0.1:8080/dracula/live/) or [visual replies playground](http://127.0.0.1:8080/dracula/replies/).

```sh
python web/docs/serve.py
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

Run the commands below from the repository root. For WebAssembly builds, install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30), LLVM with Clang and `wasm-ld`, and the [Blood CLI](../docs/blood-0.0.30.md). Place the tools on `PATH` or set `BLOOD_EXE` and `BLOOD_WASM_LD` to their executable paths.

| When you edit | Run | Output |
| --- | --- | --- |
| [Demo](app/main.blood) | `dracula wasm` | `docs/live/surface.wasm` |
| [Gallery examples](gallery/app) | `dracula wasm --gallery` | `docs/gallery/components.wasm` |
| [Native reply playground](replies/main.blood) | `dracula wasm --replies` | `docs/replies/replies.wasm` |
| [WebUI tokens](../docs/live/blood/tokens.css) | `python tools/web_tokens.py` | `pkg/dracula_web/tokens.blood` and [site and canvas fonts](../docs/live/blood/fonts.css) |
| [Catalog](gallery/catalog.py), desktop snippets, API, CLI help or setup instructions | `python web/gallery/catalog.py` | [JSON](../docs/gallery/catalog.json), [index](../docs/llms.txt), [full text](../docs/llms-full.txt) and [Markdown references](../docs/reference) |

Rebuild all three modules after changing shared Blood code. The build script stages an isolated workspace, fetches the pinned dependencies, runs `blood check --frozen` and compiles a release module for `wasm32-unknown-unknown`. Add `--offline` when dependencies are cached.

The catalog generator uses Python 3.9+ and its standard library. It reads example names from [cards.blood](../examples/gallery/cards.blood), code snippets and shared usage hints from [inspector.blood](../examples/gallery/inspector.blood) and parameter types from the public Blood signatures. It also reads the setup instructions and counter from the root README, CLI-HELP.txt, the native model, VERSION and the workspace toolchain. Regenerate after changing any of these. Update GROUPS and MAIN_ONLY when adding or releasing components. Keep the entry order aligned with [select_example](gallery/app/main.blood), which maps each page to its preview.

## Check the published files

Use Node.js 22.7 or newer and Python 3.9 or newer. Run these checks after rebuilding.

```sh
node web/smoke.mjs
node web/gallery/smoke.mjs
node web/stream_test.mjs
python web/gallery/catalog.py --check
python tools/web_tokens.py --check
```

The [demo test](smoke.mjs) sends input through the browser adapter at four viewport widths. The [gallery test](gallery/smoke.mjs) checks all 65 examples at four sizes, including keyboard navigation, text input, selection, focus restoration and animation. It also compares all 195 Markdown pages with the catalog and checks the three indexes. Both run without browser or npm dependencies. The last command checks whether all generated references match their sources without rewriting any files.

The optional [Chrome test](gallery/focus_test.py) measures the vertical alignment of the English and Chinese button labels at six display scales. It also checks playback and real mouse, touch and keyboard events in light and dark themes. It starts a local server for `docs/` and uses an installed copy of Google Chrome.

```sh
python -m pip install playwright
python web/docs/smoke.py
python web/gallery/focus_test.py
python -B web/replies_test.py
```

The [guide test](docs/smoke.py) serves local files to Chrome under the public origin to exercise same-origin links, search, language switching, Markdown copy and interactive previews. Run `python web/docs/smoke.py --live` after deployment to check GitHub Pages.

The [visual replies test](replies_test.py) checks progressive text, pending previews, scroll position, cancellation and reduced motion. It also covers native actions, the isolated HTML preview, disabled scripts and external resources, theme changes, CJK button widths and recovery from malformed replies. The [stream suite](stream_test.mjs) feeds arbitrary byte boundaries into the same Blood decoder used by the desktop example. See the [integration guide](../docs/genui.md#stream-openai-events) for both APIs.

## Attribution

The self-contained WebUI theme adapts semantic colors, sizing and timing from [Ashlar UI tokens](https://github.com/ashlarjs/ashlar-ui/tree/main/packages/tokens) under the [MIT License](https://github.com/ashlarjs/ashlar-ui/blob/main/LICENSE), © 2026 sinhong2011.

The [browser runtime](../docs/live/blood) handles Blood 0.0.30 wheel events and retains compatibility with older WASM examples. It adapts [Blood ui.web v0.0.26](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/ui/web/js), © 2026 Anomaly, distributed under the [MIT License](../docs/live/blood/LICENSE). Dracula’s examples and gallery use [Dracula’s MIT License](../LICENSE). The [Ashlar UI button documentation](https://ashlarui.com/docs/button) inspired the gallery’s preview, code and API layout.
