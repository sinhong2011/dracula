# Dracula in the browser

[Live demo](https://sinhong2011.github.io/dracula/live/) · [Desktop gallery](../examples/gallery) · [Dracula](../README.md)

The [Blood view](app/main.blood) draws the same segmented controls, slider, switch and progress ring used by the desktop framework. Drag the slider or focus it and press Home, End or an arrow key. Switch languages and themes while the value stays in place.

[bridge.blood](app/bridge.blood) exposes a `ui.web.Surface` with a separate state handle per window. The generated WebAssembly module has no host imports. JavaScript forwards events, draws the frames on Canvas 2D and mirrors controls into the accessibility tree. The [published files](../docs/live) include the compiled module, so previewing the demo only needs a static HTTP server.

## Preview

From the repository root, start a local server and open [the preview](http://127.0.0.1:8080/live/).

```sh
python -m http.server 8080 --bind 127.0.0.1 --directory docs
```

With Node.js 22.7 or newer, run `node web/smoke.mjs` from the repository root to test the published module at four viewport widths. It sends pointer events through the browser adapter and checks the resulting values, language and theme.

## Rebuild

Install [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26), LLVM with Clang and `wasm-ld`, and PowerShell 7. Place the tools on `PATH` or point `BLOOD_EXE` and `BLOOD_WASM_LD` at their executables.

```sh
pwsh -NoProfile -File ./web/build.ps1
```

The script stages [the core package](../pkg/dracula) and the web app in an isolated workspace under `web/dist/`. It fetches the pinned dependencies and checks the workspace, then compiles with `--target wasm32-unknown-unknown --emit cdylib --release --frozen` and replaces `docs/live/surface.wasm`. Use `-Offline` when the dependencies are already cached.

## Attribution

The [browser runtime](../docs/live/blood) adapts [Blood ui.web v0.0.26](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/ui/web/js), © 2026 Anomaly, distributed under the [MIT License](../docs/live/blood/LICENSE). The renderer uses the Canvas 2D path, and the host exposes the gallery slider’s numeric value and forwards keyboard navigation to Blood. The gallery uses [Dracula’s MIT License](../LICENSE).
