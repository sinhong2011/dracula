# TypeScript in a native window

Use `--template typescript` on the main branch to build a Blood app with an interactive WebView. A native button and a [TypeScript counter](../examples/bridge/typescript/web/main.ts) share one model. The CLI bundles the page into the executable. Users of the packaged app need the platform [WebView runtime](bridge.md), with no Node.js installation or development server.

## Run the example

Install the [desktop build tools](../README.md) and Node.js 20 or newer. From the framework checkout in PowerShell 7, run

```powershell
./dracula.ps1 new ../Desk --template typescript
Set-Location ../Desk
./dracula.ps1 dev
```

Click **+1 from Blood**, then **+1 from web**. Both rows should show 2. Start **Auto +5** and click **Stop** before the stream ends. Change the label in `web/counter.ts` and save. The native value survives the edit.

The first online `new --template typescript` installs the pinned esbuild toolchain for the current user. You can also prepare it separately. These commands work from a checkout with `./dracula.ps1` in place of `dracula`.

```sh
dracula frontend setup
dracula frontend
dracula new SecondDesk --template typescript --offline
```

`frontend` verifies the cache. `frontend setup --offline` also requires a complete cache. Warm Blood and any platform SDK dependencies before the first offline build. Plain [version 1](bridge.md#bundle-web-files) pages and native templates work without Node.

## Entry and imports

The [manifest](../examples/bridge/typescript/dracula.web.json) declares a fragment and one entry. This version is independent of the [bindings schema](bridge.md#share-types-between-blood-and-typescript).

```json
{
  "version": 2,
  "html": "web/index.html",
  "entry": "web/main.ts"
}
```

For a smaller example, replace `web/index.html` with `<output></output>` and use this entry. Save it as `web/main.ts`. Leave the generated client and native counter in place.

```ts
import './style.css'
import { call, on, type RecordData } from './dracula'

export function mount(root: HTMLElement, signal: AbortSignal) {
  const output = root.querySelector('output')!
  const show = ({ count }: RecordData<'Count'>) => {
    if (!signal.aborted) output.value = String(count)
  }
  const off = on('counter.changed', show)
  call('counter.add', { delta: 0 }, { signal }).then(show).catch(error => {
    if (!signal.aborted) output.value = String(error)
  })
  return off
}
```

The named `mount` export runs synchronously. Return a cleanup function or nothing. Start asynchronous work inside the function. Use the signal for DOM listeners and cancel timers or dispose a framework root in cleanup. The generated client scopes native calls, event subscriptions, [streams](bridge.md#stream-records-and-cancel-work) and [plugin clients](services.md#connect-a-trusted-page) to this mount. Calling `window.dracula` directly bypasses this lifecycle.

Use [system fonts](system-fonts.md#webui) through `var(--font-sans)`. For a button in a different language, set its own `lang` and inherit only the size. The shorthand `font: inherit` would also replace the button's regional font family.

### Local packages and JSX

Install browser dependencies under `web/node_modules`. Commit your package manifest and lockfile. The CLI never invokes the project's package manager or lifecycle scripts. For example, create `web/package.json` containing `{"private":true}` in a fresh template, then run

```sh
pnpm --dir web add --ignore-scripts --save-exact preact@10.29.1
```

Set `entry` to `web/main.tsx` and put the following in that file. Use `<main></main>` for the fragment. This counter owns local component state, so a script replacement resets it. CSS-only edits preserve it.

```tsx
/** @jsxImportSource preact */
import './style.css'
import { render } from 'preact'
import { useState } from 'preact/hooks'

function Counter() {
  const [count, setCount] = useState(0)
  return <button onClick={() => setCount(count + 1)}>計數 {count}</button>
}

export function mount(root: HTMLElement) {
  render(<Counter />, root)
  return () => render(null, root)
}
```

For editor checks on this example, set `compilerOptions.jsx` to `"react-jsx"`, `compilerOptions.jsxImportSource` to `"preact"` and `include` to `["**/*.ts", "**/*.tsx"]` in `web/tsconfig.json`. The bundler uses automatic JSX and the per-file pragma above. It does not run a TypeScript checker or project plugins.

### Inputs and limits

- Import browser JavaScript, TypeScript, JSX, TSX, JSON and CSS using literal paths. CSS `@import` and `url(...)` can reference local files. PNG, JPEG, GIF, SVG, WebP and AVIF images become data URLs. Use the optional [assets map](bridge.md#bundle-web-files) for placeholders in the HTML fragment.
- Keep the entry and its sources in `web/`. Use regular files. Package links within `web/node_modules` can point to a pnpm virtual store in the same tree. A workspace link to another checkout or an ancestor's dependencies will fail. Source changes inside `node_modules` are ignored by the watcher. Save an app source file after reinstalling a dependency.
- The [compiler](../tools/web-bundle.cjs) produces a minified ES2020 browser bundle with `process.env.NODE_ENV` set to `production` in development and packaging. There is no chunk server. Avoid Node built-ins, remote imports, computed import paths and dynamic code evaluation.
- The module graph has a 512-file and 8 MiB input budget. The fragment and explicit assets share a separate 512 KiB input budget. The complete embedded page including HTML, styles, scripts, expanded images and mount runtime must fit in **512 KiB**.
- Only bundle code and dependencies you trust. Keep model-generated replies in [the isolated preview](genui.md) with scripts and bridge access disabled.

## Save, check and ship

`dev` keeps a compiler process alive between saves. Each build reads a fresh graph. CSS updates the current view in place. Changes to script output or markup replace the mount and restore [keyed fields and scroll positions](bridge.md#refresh-a-running-page). A failed compilation leaves the generated file untouched. If new code throws synchronously during mount, the previous view stays visible. Fix the error and save again. Changes to Blood or the contract restart the native preview.

Run the following in the app directory, with a TypeScript compiler on PATH for the optional third command.

```sh
dracula bindings --check
dracula assets --check
tsc --noEmit -p web/tsconfig.json
dracula package
```

`bindings` and `assets` regenerate files when called without `--check`. Commit the generated files if teammates build directly with Blood. The CLI prepares the page again for [packaging](package.md). Existing projects can use a current toolkit to run `dracula bindings` and `dracula assets` from the project directory after updating the manifest and entry.

## Compiler cache

[Setup](../tools/frontend.ps1) verifies both registry archives and the extracted files against pinned hashes for esbuild 0.28.2. Assets, checks, watch sessions and packaging use a verified local installation. If verification fails, move the named version and platform folder aside, then run `dracula frontend setup` again.

| System | Default cache root |
| --- | --- |
| Windows | `%LOCALAPPDATA%\Dracula\sdk\frontend` |
| macOS | `~/Library/Caches/Dracula/frontend` |
| Linux | `$XDG_CACHE_HOME/dracula/frontend` or `~/.cache/dracula/frontend` |

Set `DRACULA_FRONTEND_CACHE` to an absolute local directory to share a cache between checkouts. The [verification results](framework-comparison.md#typescript-frontend-verification) include extracted desktop applications and live edits.
