# Use Dracula with Blood 0.0.30

[Back to Dracula](../README.md) · [CLI commands](../CLI-HELP.txt) · [Linux setup](linux.md)

This guide covers the v0.7.0 native CLI. For Windows x64 and Apple silicon, see [installing the release](../README.md#install-the-cli) and [upgrading from v0.6.0](../README.md#upgrade-from-v060). For projects pinned to the older Blood 0.0.26 toolchain, use the [v0.5.0 documentation](https://github.com/sinhong2011/dracula/tree/v0.5.0).

## Build the CLI from a checkout

Put [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) and Git on PATH. When you have multiple Blood installations, set `BLOOD_EXE` to the full compiler path for Dracula and use the same executable for the bootstrap build.

| Host | Tools for native builds |
| --- | --- |
| Windows x64 | Start in an x64 Visual Studio developer prompt with the C++ tools, Windows SDK, LLVM Clang and lld-link. The compiled launcher can discover the SDK from a regular terminal. |
| Apple silicon | Install Xcode Command Line Tools. Blood requires Apple Clang 17+ or upstream Clang 18+ on this target. |
| Linux x64 | Install Clang 19+ for C23 `#embed`, wgpu-native 29 and the [desktop libraries](linux.md). Packaging also uses patchelf, readelf and tar. |

Run these commands from the repository root. On Windows, use `../dracula.exe` for the output and `./dracula.exe` to run it. Keep the executable in the checkout root or its `bin` directory so it can find the templates and packages.

```sh
cd cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula doctor
./dracula new Notebook --template updates
./dracula check app --project Notebook
./dracula test app --vm -k "update suppression" --project Notebook
./dracula preview --project Notebook
./dracula build --profile --project Notebook
./dracula package --project Notebook
```

The updates example renders local fixtures. Its previews, profile JSON, archive and SHA-256 file are in `Notebook/dist/`. Run `./dracula dev --project Notebook` to rebuild and restart after a successful edit. Use `build --watch` for a build loop without launching the app. Once dependencies are cached, `dev --offline` skips fetching.

## Upgrade an existing workspace

1. Save local edits to vendored packages. Update the Dracula sources and set `toolchain: "0.0.30"` in the app's `workspace.blood`. The framework, CLI and browser example workspaces each carry their own pin.
2. In the app workspace, run `blood pkg update` and `blood pkg fetch`. Review the changes to `package.lock` before committing, including updates to unrelated dependencies. A fresh checkout with a current lockfile only needs `blood pkg fetch`.
3. For packages with platform-specific FFI, review `blood rewrite --pass ffi-links` on macOS or Linux before applying its edits. Dracula now uses a list of `Link` records with explicit targets. Browser apps using `ui.web` must grant the package its FFI permission.
4. Run `dracula check`, `dracula lint` and `dracula test` with the new launcher. The native test engine covers host effects. Use `test app --vm -k TEXT` for pure tests during edits. The VM refuses tests that need host effects.
5. Rebuild native host libraries and WASM files with the upgraded dependencies. The embed ABI still accepts older hosts. Updated hosts distinguish precise scrolling, wheel notches and page scrolling. Test a trackpad and a mouse at both ends of a scrollable view.

## Inspect incremental builds

Run `dracula cache stats --json` from the project to inspect the workspace database, shared object cache and `standard_library` store. Blood 0.0.30 uses the `f52` database format and a separate `k2-std` store. Keep caches used by older toolchains while those projects are still active.

Use `dracula build --profile --json` after the first build and again after a small edit. Compare `wall_ns`, check and emit hits, and time spent linking. A warm emit cache still leaves work for the native linker. The CLI also saves the compiler report under `dist/`.

### Timings from the updates example

In the same generated workspace, run `dracula test app -k "update suppression"` and repeat with `--vm`. Each command ran one warm-up and three timed runs with a development build of the launcher. Each run had to report exactly one passing test. These are median elapsed times including process startup.

| Host | Native | VM | Less elapsed time |
| --- | ---: | ---: | ---: |
| Windows x64 | 3,759 ms | 1,406 ms | 63% |
| Apple M1 Pro | 1,147 ms | 365 ms | 68% |
| Ubuntu x64 on WSL | 1,285 ms | 557 ms | 57% |

This comparison measures the engine choice on Blood 0.0.30 for a pure test. It does not measure an upgrade from 0.0.26 or the time to build an application. A separate warm build of the example on each host reported 102 emit hits and zero misses. Linking still accounted for 74–86% of the compiler wall time in those three individual profiles.

## Install, bundle and use the assistant reference

Run `./dracula install --prefix ../DraculaKit` to install into a new directory. Add the kit's `bin` directory to PATH. The installer leaves existing directories and shell settings untouched. Use `./dracula bundle` for a Windows ZIP or macOS/Linux tarball with a SHA-256 sidecar. It packages the running CLI, so rebuild the release launcher first when working from source.

The kit includes the [Dracula Skill](../.agents/skills/dracula/SKILL.md), the [short index](llms.txt) and the [full reference](llms-full.txt). New projects receive `.agents/skills/dracula/SKILL.md` and `llms.txt`. Run `dracula skills install` in an existing Blood workspace to add missing files. It preserves local edits. Agents that support project skills can discover the directory. Other tools can read the same Markdown directly.

```sh
dracula docs --skill
dracula docs --lang zh-Hant
dracula docs --lang zh-Hans
dracula docs --full
```

## Platform tools

All commands run from Blood without PowerShell or Go. Use `dracula add`, `adopt`, `sync` and `update` for vendored sources. Run `dracula cache clean --dry-run` before clearing a workspace. The native updater and the WebView bridge use C for operating system APIs.

| Task | Additional tools |
| --- | --- |
| Windows WebViews | The CLI verifies the pinned WebView2 1.0.4402.50 SDK. The initial fetch uses system curl and tar. Offline builds reuse the verified cache. Install the WebView2 runtime on the target PC. |
| Managed web assets | `dracula assets` and `dracula bindings` use Blood. TypeScript and JavaScript modules require Node.js 20+, tar and the pinned esbuild package. Run `dracula frontend setup` once before working offline. |
| WASM | Use Clang and wasm-ld with `dracula wasm`, `dracula wasm --gallery` or `dracula wasm --replies`. |
| Review | `dracula ui-review` runs the [existing review engine](ui-review.md) with Python. The native preview build calls the Blood CLI. |
| Packaging | Windows installers use NSIS 3. macOS uses ditto, codesign and hdiutil. Signing and notarization require your platform credentials. Ordinary Mac archives use ad hoc signing. |
| Signed updates and extensions | The [updater](updates.md) uses system curl and Blood's Ed25519 API. [Extension signing](extensions.md) uses OpenSSL, available with Git for Windows or on macOS. |

Run `blood run tools/ci.blood` from a checkout to check the framework and native tools. The release check, `blood run tools/ci.blood -- --release`, also extracts the actual kit, installs it into a disposable directory and exercises signed updates locally on Windows and Apple silicon. It does not publish.

For a narrower check after `dracula frontend setup`, run `blood run tools/scaffold_smoke.blood -- /absolute/path/to/dracula`. It creates all 14 templates offline and compares their Skill and index with the checkout. It also verifies that reinstalling the Skill preserves local edits. With a logged-in desktop, run `blood run tools/desktop_smoke.blood -- /absolute/path/to/dracula` on Windows or macOS to launch the hybrid, services, SQLite and bridge examples.

The legacy launchers and updater have been removed from `main`. If an older launcher is on PATH, use the executable from the checkout or install the new kit into a fresh directory and put its `bin` directory first. Run `dracula doctor` to check which compiler and kit are active.

See the upstream notes for [wheel events](https://github.com/anomalyco/blood/releases/tag/v0.0.28), [package and FFI changes](https://github.com/anomalyco/blood/releases/tag/v0.0.29) and [compiler requirements](https://github.com/anomalyco/blood/releases/tag/v0.0.30).
