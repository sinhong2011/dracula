# Dracula desktop and embedding capabilities

This comparison covers the source checkout on [Blood 0.0.30](blood-0.0.30.md). Check the [release notes](https://github.com/sinhong2011/dracula/releases) before relying on an installed CLI. The tables record the original runs, including measurements from earlier toolchains and test drivers. The [Blood CLI checks](#blood-0030-cli-verification) describe the current test entry points. Timings here cover Dracula alone.

| Developer task | Dracula today | What remains to match the reference |
| --- | --- | --- |
| Mix native controls and a web frontend in one window | [Shared counter](bridge.md) embeds a [multi-file page](bridge.md#bundle-web-files) including styles, scripts and optional data images. The [hybrid template](genui.md#run-the-example) displays generated HTML in a script-disabled preview. Hosts include WebView2, WebKit and [WebKitGTK](linux.md#run-webui-in-a-gtk-window). | [MyGo hybrid apps](https://github.com/egoist/mygo) can use a complete frontend toolchain. Dracula bundles [TypeScript, JSX and local browser packages](typescript.md) with a [tested CLI template](#typescript-frontend-verification). The page is limited to one 512 KiB fragment. Larger apps, custom bundler plugins and framework-specific hot replacement need a separate workflow. |
| Use a typed client | [Blood records](../examples/bridge/contract.blood) and a list of public operations generate [native dispatch and TypeScript](bridge.md#share-types-between-blood-and-typescript). The compiler checks handler types. Both sides validate nested records, lists and nullable values at runtime. | [MyGo bindings](https://github.com/egoist/mygo/blob/main/docs/bindings.md) support a wider set of native types. Dracula reads a dedicated file and requires an explicit mapping for each method. |
| Stream results and input | [Streams](bridge.md#stream-records-and-cancel-work) support typed chunks, iterable sources, one outstanding item per request, a final result, AbortSignal and cancellation on early iterator exit or page replacement. | [MyGo channels and sources](https://github.com/egoist/mygo/blob/main/docs/bindings.md#channels) support multiple parameters and a context for canceling underlying operations. Dracula supports one source and one output channel per stream. Work advances cooperatively on the UI thread. Background work launched separately still needs application-managed cancellation. |
| Browse and edit records | The [advanced grid](advanced-grid.md) virtualizes both axes. It supports custom cells, variable heights, pinned groups, range and column selection, editing, multi-column sorting, header resizing, saved layouts and moving rows with the mouse or keyboard. [Desktop and browser checks](#advanced-grid-verification) cover the file example. | [MyGo Table](https://github.com/egoist/mygo/blob/main/docs/ui/table.md) measures rendered content automatically and supplies menus and drag-out support. In Dracula the application provides heights or a measurement callback and handles menu requests. Row moves stay on one unsorted page. |
| Share system integrations | [Service plugins](services.md) register in Blood with startup, cleanup and separate grants for WebView methods and events. [SQLite notes](sqlite.md) adds native storage alongside the watcher and tray. | [MyGo plugins](https://github.com/egoist/mygo/blob/main/docs/plugins.md) also include HTTP, WebSockets, terminal and other services. Dracula includes [background HTTP and WebSockets](network.md), [app activation](activation.md) and [credentials and permissions](system.md) on Windows and macOS. The watcher samples one path and apps validate plugin payloads. |
| Save local records | [Native SQLite](sqlite.md#query-execute-and-batch) supports files, in-memory databases, read-only handles, bound parameters, all five storage classes and atomic batches. The [sample](../examples/sqlite/notes.blood) exposes named operations to a trusted page. | [MyGo SQLite](https://github.com/egoist/mygo/blob/main/docs/plugins/sqlite.md) includes a general TypeScript SQL client and ships its own engine. Dracula uses the OS library, synchronous operations and bounded result sets. Page code supplies no SQL in the template. |
| Iterate on a running application | The [native CLI](blood-0.0.30.md) restarts an app after a successful edit with `dracula dev`. Use `dracula build --watch` to rebuild without launching. For managed web pages, [live refresh](bridge.md#refresh-a-running-page) preserves the native model, restores keyed fields, focus and scroll, and keeps the last working page after an error. | [NSH development](https://nsh.dev/docs/dev-server-and-debugging/) also covers other host platforms and debugging. Native or contract changes trigger restarts. Web remounts may lose module state and unkeyed fields. |
| Deliver an app | [Packaging and signing](signing.md) creates ZIPs, per-user Windows installers and macOS disk images. [Linux packaging](linux.md#package-and-install) produces a portable archive, desktop launcher and Debian package. Distribution signing and Apple notarization are opt-in. | [MyGo distribution](https://github.com/egoist/mygo/blob/main/docs/distribution.md) also covers RPM, Arch PKGBUILDs, universal Mac apps and more extensive app metadata. Production credentials and clean-machine installation still need verification. |
| Update an installed app | The [updater](updates.md) signs feeds and optional notes. The [native window](update-client.md) shows intervening releases, checks daily while open, saves reminders and skips, and asks before installation. Failed startup triggers [rollback](#application-update-verification). | [MyGo updates](https://github.com/egoist/mygo/blob/main/docs/updates.md) also cover delta downloads and hosted publishing. Dracula uses direct feeds, full ZIPs and one pinned key. Automatic download options, release dates in the UI, key rotation and recovery after interrupted replacement remain open. |
| Embed a view in an existing app | The [embed template](embedding.md) builds a C SDK and shared library. Win32, AppKit and GTK 4 hosts mount multiple independent Blood scenes, resize them and exchange messages. See [desktop](#desktop-embedding-verification) and [Linux](#linux-verification) checks. | [NSH embedding](https://nsh.dev/docs/embedding/) also documents a GPUI host. Dracula copies BGRA frames, lacks per-control native accessibility in the child and keeps the Windows DLL mapped until exit. A GTK embedding client still owns the layout of any browser widgets outside a Blood view. |
| Load optional features at runtime | [Signed tools](extensions.md) for trusted WebViews support bundled defaults, local files or bytes, API compatibility, activation trials, live replacement and uninstall with a retained minimum build. [Desktop verification](#extension-verification) covers both hosts. | [NSH extensions](https://nsh.dev/docs/extensions/) can use the native component runtime, delegated signing certificates, asset namespaces, runtime profiles and update feeds. Dracula runs a single JavaScript entry per tool in a trusted WebView and pins publisher keys directly. |

## Desktop gaps by use case

For a chat window that streams generated UI, the first limits to test are the size of the trusted frontend and whether the UI thread stays responsive. For a desktop release, start with installation and recovery. Each row below describes a check that would close part of the gap.

| Area | What a stronger example would demonstrate |
| --- | --- |
| Hybrid UI and bindings | Load a trusted frontend larger than 512 KiB, cancel a long-running native operation on navigation and keep rendering other conversations. A [generated reply](genui.md) must still have no access to privileged methods. |
| Data grid and text | Resize a column and automatically remeasure wrapped cells. Drag a row into another view. Check input composition and focus with a real IME and a screen reader in addition to the [system font tests](system-fonts.md). |
| System services | Add a terminal session alongside the cancellable HTTP and WebSocket jobs and verify cleanup on close. |
| Development | Preserve application state through a native edit, and preserve frontend module state while editing a running page. [Live refresh](bridge.md#refresh-a-running-page) currently covers a narrower set of edits. |
| Distribution and recovery | Install with trusted platform signatures on clean machines, then test a delta, a key change and an interruption during replacement. Linux also needs a tray and update client. |
| Embedding and extensions | Expose individual controls to host accessibility tools, mount a view in a GPUI host and load independently signed packages that can render native components. Current [runtime extensions](extensions.md) run in trusted WebViews. |

## Evidence to collect for each capability

Use a small consumer project to exercise the public API. Check failure paths alongside successful calls. For Windows x64 and Apple silicon, test both development builds and the extracted shipping artifact where packaging matters. Keep screenshots, event traces or functional assertions appropriate to the change. A browser preview alone cannot establish native host behaviour.

The [bridge test guide](bridge.md#check-the-integration) covers the first three rows. UI behaviour is exercised in the [native gallery](../examples/gallery/gallery_tests.blood) and [browser interactions](../web/gallery/focus_test.py). Earlier adoption tests covered existing applications and preservation of local edits.

### Blood 0.0.30 CLI verification

The [native CLI](../cli/main.blood) supports `build --profile` with or without `--watch`, package-scoped tests and read-only `cache stats --json`. Use `cache clean --dry-run` to preview cleanup. Windows x64, M1 Pro and Linux x64 under WSL passed `dracula test app --vm -k "update suppression"` in the updates template. The [cache tests](../cli/cache_tests.blood) passed on all three, including a mixed-format fixture. The current workspace counts its default `f52` store, while `standard_library` reports the separate `k2-std` cache.

The [portable packager](../cli/archive.blood) produced a Windows ZIP with UTF-8 filenames, a Mac ZIP whose extracted app passed strict ad hoc signature verification, and a Linux tarball that installed under a temporary prefix. The [Blood packager checks](../tools/package_smoke.blood) also passed on Windows x64, Apple silicon and Linux x64 under WSL. Windows and Mac runs included installers, the relocated desktop host, WebUI and signed update metadata. Linux runs checked native and WebUI tarballs, Debian packages and a relocated C host.

Run `blood run tools/ci.blood` in the checkout to build and test the CLI, framework, managed web assets, platform packages and SDK. Add `-- --release` to verify an extracted toolkit and exercise its installed launcher. The CLI, watcher, cache commands, installer builders and [updater](../tools/update_blood/main.blood) run in Blood. See [signing](signing.md), [updates](updates.md) and [extensions](extensions.md) for platform requirements.

### TypeScript frontend verification

The [current WebUI test](../tools/web_smoke.blood) checks offline template creation, bindings, generation and rejection of stale assets. Earlier desktop tests ran a packaged TypeScript counter with a nested entry, decoded SVG, CSS, generated bindings and a native stream. The edit test changed a running project and waited for the view to acknowledge each save. Times include the watcher delay. These are single observations on the test machines.

| Check | Windows x64 | macOS on M1 Pro | Linux x64 in WSL Ubuntu |
| --- | --- | --- | --- |
| Strict type check and extracted package | WebView2 ZIP passed | WebKit ZIP and ad hoc signature passed | WebKitGTK tarball passed on Xvfb |
| Imported CSS, same DOM | 270 ms | 208 ms | 263 ms |
| Imported TypeScript, same native process and binary | 268 ms | 245 ms | 232 ms |
| Reject invalid syntax and a missing import | 204 and 189 ms | 167 and 141 ms | 153 and 177 ms |
| Roll back a failed mount, then recover a draft and selection without duplicate events | 198 and 207 ms | 194 and 197 ms | 218 and 214 ms |

On both Windows and macOS the installed toolkit produced the same 12,599-byte page. Earlier compiler tests exercised imports, package links, limits and restart after a worker exited. Toolchain tests covered offline setup and corrupted archives. A separate Windows browser check exercised the [Preact example](typescript.md#local-packages-and-jsx) with pnpm. There is no built-in semantic type check or framework state transfer on script edits.

### Bridge v2 verification

| Check | Windows x64 | macOS on M1 Pro |
| --- | --- | --- |
| Install a local toolkit archive, create an offline bridge project, verify bindings and run Blood check and lint | Passed | Passed |
| Change a native return type and require a compiler error at the generated call site | Passed | Passed |
| Run the extracted sample with a compiled TypeScript client, Unicode, lists of records, nullable fields, invalid inputs, oversized replies and native events | Passed with WebView2 | Passed with WebKit and strict verification of the ad hoc signature |
| Watch the contract, manifest and stylesheet, then recover from malformed edits | Four builds, no duplicates | Four builds, no duplicates |
| Refresh the running page after CSS, HTML and JavaScript saves | Same PID and binary. 186, 135 and 138 ms | Same PID and binary. 150, 136 and 149 ms |
| Reject broken JavaScript and recover with a script containing 180 KB of Unicode comments | Recovered in 204 ms | Recovered in 175 ms |
| Launch an extracted app after moving the original web directory | CSS, scripts, SVG, native calls and production bootstrap verified | Same checks and strict signature verification passed |
| Load daily, weekly and daily HTML in one generated hybrid app | All three documents became visible | All three documents became visible |
| Switch the packaged bridge from Traditional to Simplified Chinese | Both language tags and computed font stacks passed. [Chromium glyphs](system-fonts.md#webui) confirmed both Windows UI families | Both language tags and computed font stacks passed |
| Start the [counter page](../examples/bridge/smoke.blood), stop at one, restart and increment once more | Finished at seven | Finished at seven |
| Cancel one of two streams, abort a pending read, echo typed records and reject malformed input or output | Passed | Passed |
| Replace a document and close a live view with one unacknowledged chunk each | Zero jobs after both transitions | Zero jobs after both transitions |
| Fill the inbox and enqueue another 32 cancellations | FIFO order preserved | FIFO order preserved |

Refresh times are one local sample per edit, measured from file write through receipt of the in-page state checks. They include watcher debounce and the native round trip. The macOS host logged a sandbox extension warning for the temporary extraction path. The app completed the acknowledgement exchange and exited successfully. This exercise covers local archives. Distribution signing, notarization and installation on a clean end-user machine remain separate checks.

## Linux verification

The [current Linux package test](linux.md#verification-and-boundaries) passed with `--web` on Ubuntu 24.04 under WSL2, Blood 0.0.30 and Clang 19. It checked WebKitGTK and SQLite dependencies in the extracted executable and Debian metadata. The test environment mounted GTK and WebKitGTK libraries and their dependency information from staged Ubuntu packages.

The following table records earlier Ubuntu 24.04 x86_64 runs under WSL2. The machine used a private mount for compiler headers and wgpu-native. Mesa software rendering and GTK's Cairo renderer were used for the test.

| Scenario | Evidence |
| --- | --- |
| Build the toolkit, install the local archive into a path with spaces, scaffold a project and package it | Native launcher, doctor, check, lint, native tests and scaffolding passed |
| Build the GTK 4 example against the relocated release SDK | [GTK host](embedding.md#run-the-linux-host) on WSLg Wayland and Xvfb. Independent messages, pointer cancellation, keyboard, resize and teardown passed. The driver test exercised 1×, 1.25× and 2×. The Chinese title changed between locales and returned to the same pixels after rescaling. |
| Resolve Chinese fonts and switch locale per view | [Fontconfig test](../tools/linux_font_test.c) and [two-view capture](images/embed-linux.png). A 2× GTK host build passed ASan and UBSan with leak checks disabled. |
| Launch the archive and Debian app without the developer's library search path | Validated the desktop files and private library resolution. Installed the archive to a per-user prefix containing spaces and Chinese. Extracted the Debian package. [X11 input](../tools/linux_window_test.py) verified two increments, two decrements, pixel changes and clean close on each. |
| Run the [packaged WebUI apps](../tools/linux_web_window_test.py) on Xvfb | Both rows in the [shared counter](images/bridge-linux.png) reached two and reset together, including after resize. The [hybrid reply](images/hybrid-linux.png) switched between five daily bars and two weekly bars using native buttons. |
| Exercise [WebKitGTK isolation](../tools/linux_web_tests.c) | With no page CSP, a preview had scripts disabled and the loopback server received no connection. Verified hidden startup, showing and hiding a populated window, changes in minimum size, clipping, page replacement and ordered delivery of 32 messages followed by 32 cancellations. |
| Start the typed client from an extracted tarball | Xvfb and WSLg Wayland passed calls, events, concurrent streams, duplex records, cancellation, replacement and close. A separate packaged run verified the change from Traditional to Simplified Chinese and both computed CSS font stacks. |
| Verify offline assets and live refresh | CSS, scripts, Unicode, a data image and native calls worked after extraction. CSS, HTML and JavaScript edits took 270, 241 and 191 ms in one local run. Focus, keyed inputs and the native model survived. A broken script recovered on the next valid save. |

Standalone native apps use Blood's Wayland/X11 shell. For mixed windows the [WebUI runner](../pkg/dracula_web/desktop.blood) uses GTK 4 and [WebKitGTK](https://webkitgtk.org/), also documented by [NSH on Linux](https://nsh.dev/docs/linux/). The local tests used WebKitGTK 2.52.6 with its process sandbox enabled. Linux currently lacks [tray integration](../pkg/dracula_tray/tray.c) and [signed app updates](../pkg/dracula_updates/updates.c). Hardware acceleration and a system-wide Debian installation remain unverified.

## Desktop embedding verification

The [package test](../tools/package_smoke.blood) generates an app, builds the embedded SDK in development and release modes and copies the release SDK into a directory containing spaces and a Chinese character. With `--host`, the native examples compile there with Clang and warnings treated as errors. The [core test](../tools/embed_core_tests.c) uses the same shared library with synchronous test parents to check frame counts and error handling independently of platform scheduling.

| Scenario | Windows x64 | Mac M1 Pro |
| --- | --- | --- |
| Build a development and release SDK, relocate it and load the library | [Win32 child HWNDs](images/embed-windows.png) | [AppKit child NSViews](images/embed-macos.png), strict ad hoc signature check |
| Two models, independent input, host updates, theme swap, toolbar sum, resize and click after resize | Passed, including Tab and Enter | Passed, including Space and marked text submission |
| Remove one view, mount another, close the parent before releasing the remaining handles | Passed, including host reopen | Passed, including removal from the superview |
| Render 320 × 192 points at 1×, 1.25× and 2× | 320 × 192, 400 × 240, 640 × 384 pixels | 320 × 192, 400 × 240, 640 × 384 pixels |
| Change the title from Traditional to Simplified Chinese and back, passing through a 1× surface before restoring 2× | [Windows sample](images/system-fonts-windows.png). Original pixels restored | Original pixels restored |
| Read idle state and request another draw without advancing the frame count | Passed | Passed |
| Reject malformed launches and calls, protect another view's queue and refuse closing a busy module | Passed | Passed |
| CLI tests for ABI mismatch, edited outputs, linked paths and license selection | Passed, including rollback with a locked DLL | Passed |

These tests use native event handlers and real rendered pixels. They do not cover physical IME candidate placement, a screen reader, a production signature, or sustained animation throughput. The [integration guide](embedding.md#limits-and-verification) describes the native trust boundary and resource limits.

## Extension verification

The original [scenario](../tools/extension_scenario.blood) used a disposable host ID and signed subsequent builds after packaging the host. It checked the stored record and UI independently. A failed activation left the running counter in place.

| Exercise | Windows x64 | Mac M1 Pro |
| --- | --- | --- |
| Extract the toolkit, create the writing desk, embed a signed first build and launch the packaged app | WebView2 passed | WebKit passed with strict ad hoc signature verification |
| Reject a modified package, a different key, the wrong host, a newer API minor and an ungranted capability | Passed | Passed |
| Fail build 2 during async activation, edit the open draft and verify the original listener still updates one counter | Passed | Passed |
| Install build 3 with over 36 KB of UTF-8 text in the same process, check draft retention and one listener, refuse build 1 | Passed | Passed |
| Relaunch with build 3, remove it, confirm no listener remains and refuse an older install despite removal | Passed | Passed |
| Verify the [native primitives](../tools/extension_native_tests.py) with eight competing writers and reject stale writes | Passed | Passed |
| Compare every byte of an embedded package after CRLF source conversion | Blood VM passed | Blood VM passed |

The macOS WebView logged a sandbox extension warning for the temporary extraction path on both launches. The acknowledgements, on-disk comparisons and exit statuses passed. Separate [Chromium and WebKit tests](../tools/extension_runtime_tests.mjs) on Windows cover multiple simultaneous tools, async cancellation, malformed scripts, cleanup deadlines and page teardown. The [native tests](../pkg/dracula_web/extensions_tests.blood) also check that the loader stays out of previews. A trusted script runs in the page's JavaScript realm. It can access the same global APIs as the page. The tests do not establish isolation between independently authored tools. A local user who can rewrite the store can remove its minimum-build record.

The recorded extension checks used Blood 0.0.26. For the current checkout, follow [extension authoring](extensions.md#sign-your-own-tool) with Blood 0.0.30 and OpenSSL. The [Blood test](../tools/extensions_smoke.blood) checks compatibility with the signed example, creates a temporary key, packs and verifies a tool and compares the embedded bytes in the VM. The file and storage tests need Python 3.10+ and Clang with the platform SDK. On Windows use an x64 developer prompt, `"%CD%\dracula.exe"` as the launcher path and `python` in place of `python3`. The JavaScript tests use an existing Playwright installation with Chromium and WebKit. Set `NODE_PATH` to its `node_modules` directory if necessary.

```sh
blood run tools/extensions_smoke.blood -- "$PWD/dracula"
python3 tools/extension_native_tests.py
node --test tools/extension_runtime_tests.mjs
```

## Application update verification

Run the [local update exercise](updates.md#try-it-without-publishing) on an interactive desktop. It generates a fresh Ed25519 key and builds six versions of the [native app](../examples/updates/main.blood) behind a loopback HTTP server. It uses a disposable copy with automatic acceptance and a deliberate startup failure. The [template](update-client.md) checks after opening its first window and waits for confirmation. Its [offline preview](../examples/updates/preview.blood) also ran in new projects on [Windows](images/updates-windows.png) and [M1 Pro](images/updates-macos.png).

| Exercise | Windows x64 | Mac M1 Pro |
| --- | --- | --- |
| Start 0.1.0 with the original feed format and no release notes | Passed | Passed |
| Skip 0.1.5, reopen, review it manually and receive the newer 0.1.6 offer | Passed | Passed |
| Restore a 24-hour reminder after relaunch, override manually, reset, then let a three-second reminder expire in an open window | Passed | Passed |
| Read 0.2.0 notes across multiple pipe reads with 0.1.6 and 0.1.5 history, excluding the installed version | Passed | Passed |
| Reject a changed target after confirmation, edited release notes or history, an altered version and a damaged ZIP | Passed | Passed |
| Start 0.1.0 from the ZIP, install 0.2.0, confirm the first frame over a private pipe | Passed | Passed |
| Fail before opening 0.3.0, restore the exact 0.2.0 executable and helper, retain user files and block 0.3.0 even after a preference reset | Passed | Passed |
| Show only 0.3.0 in history, accept and start 0.4.0 | Passed | Passed |

The [desktop test](../tools/updates_smoke.py) exercises a portable installation. The [Blood helper tests](../tools/update_blood/updater_tests.blood) cover canonical versions, feed validation, release notes, signatures, ZIP extraction, partial restoration and reminders. From `tools/update_blood`, run `blood test --engine native --dev --frozen`. The helper uses the system `curl` executable for transfers. Earlier Windows setup tests used an INI substitute for HKCU, including the changed display version after an app update.

Production HTTPS hosting, real registry integration, trusted platform signing and a power failure mid-replacement remain unverified. The test's cryptographic feed signatures are real and independent of the [platform signing tests](#distribution-verification). Update controls are native and do not add any authority to AI content.

## Distribution verification

The [desktop commands](signing.md) were run with Blood 0.0.26. On both hosts the archived CLI created a new services project and packaged the application using `--installer`. The monitor smoke test ran the consumer's project-local CLI and compared the executable in the installer against the portable ZIP before exercising the application.

| Exercise | Windows x64 | Mac M1 Pro |
| --- | --- | --- |
| Package failure and retry | Preserved the previous ZIP after a checksum path conflict and replaced it on retry | Same, including the locally signed app |
| Windows setup and Mac disk image | NSIS 3.11 built a per-user installer. A temporary folder and INI file stood in for the Start menu and HKCU. Installed, rolled back a locked-file failure, rejected a directory at a managed filename, upgraded, refused a downgrade and uninstalled without deleting user data. | Mounted a read-only compressed image, checked the Applications link and license, copied the app, verified its signature and ejected the image. |
| Signing | SignTool verified a signed SDK binary. A temporary untrusted certificate signed the test setup and its embedded uninstaller. | Ad hoc signing succeeded. Changing a signed resource caused verification to fail. |
| [Run the packaged services example](services.md#verify-a-packaged-app) | Extracted the NSIS payload using 7-Zip, compared its five files to the ZIP and ran the extracted app with WebView2 | Launched the copied app after ejecting the DMG. WebKit logged the temporary-path warning described below. |

Those installer tests used disposable directories. Windows registry integration, the real Start menu, Developer ID, trusted Authenticode timestamps, Apple acceptance and Gatekeeper on a downloaded distribution remain unverified. The earlier tests simulated production signing and notary command responses. See [local verification](signing.md#verify-locally) for the checks in the current Blood test driver. No signed release was published.

## Service plugin verification

Run [the monitor](services.md#run-the-monitor) to see native and HTML labels update together. Click **Refresh** to request the latest snapshot without causing another file event. The tray stays native-only even though its adapter declares a status method.

| Exercise | Evidence |
| --- | --- |
| Reject duplicates, extra grants and missing capabilities, start in order and unwind partial setup | [Registry tests](../pkg/dracula/plugins_tests.blood) |
| Deny forged channels and disallowed methods, reject path arguments, isolate subscriptions and reserve the namespace in generated bindings | [Native routing](../pkg/dracula_web/plugins_tests.blood), [runtime](../tools/bridge_runtime_tests.mjs) and generator |
| Install the watcher in existing projects, repeat updates and create a fresh monitor | Package tests and scaffold tests |
| Observe create, same-size replacement and removal through a real WebView, query status and check denied operations | Packaged desktop test and [page assertions](../examples/services/smoke.blood) |

Windows x64 with WebView2 and macOS on M1 Pro with WebKit both passed native tests, CLI checks and the extracted bridge and monitor smoke tests. Both registered a tray icon. The macOS test verified the ad hoc signature. WebKit logged `sandbox_extension_issue_file_to_process failed` for the temporary unpacked path while the assertions passed. The test does not exercise a notarized download or automate clicking the tray menu.

An upgrade test on both systems created a tray application with WebView support from commit `1664a4d`. After `update`, the application source, app manifest and `package.lock` retained their original hashes. `check` passed. Adding `watch` and building the updated consumer succeeded.

The compiled service registry does not load independent [NSH-style extensions](https://nsh.dev/docs/extensions/). It trusts native code and checks the routes available to the embedded page. Loading separately distributed native services would require verification, compatibility, isolation and rollback checks. The [signed WebView tools](#extension-verification) already have separate tests.

## SQLite and WebView verification

| Check | Evidence |
| --- | --- |
| Add native storage to an existing project and create a hybrid app | Adoption and scaffolding tests, then local kit installs on Windows x64 and Mac M1 Pro. The installed launchers built the SQLite template. |
| Bind text, blobs and 64-bit values, check statement limits, recover after a failed commit and reject cross-thread access | [Host tests](../tools/sqlite_tests.c) and [Blood tests](../pkg/dracula_sqlite/sqlite_tests.blood) with system SQLite 3.53.4 on Windows, 3.54.0 on M1 Pro and 3.45.1 on Ubuntu 24.04. |
| Save a mixed-language note containing markup, archive it in the page, relaunch, restore and reject eight invalid requests per launch | Extracted application with a [test entry](../examples/sqlite/smoke.blood) passed on all three hosts. Mac ad hoc verification passed with the same WebKit log message as the file monitor. |
| Check the normal Linux executable and Debian dependencies | WebKitGTK tests checked the archive and Debian metadata under WSL with GTK and WebKitGTK staged from Ubuntu packages. The [window test](../tools/linux_web_window_test.py) typed a note in a private Xvfb session and read the SQLite file after each UI change. |
| Check page visibility separately from message delivery | A [Windows comparison](bridge.md#when-a-webview-works-but-looks-empty) shows why a successful call can still leave a blank page. The [probe](../pkg/dracula_web/surface_probe.blood) detected the original background on both the monitor and editor. All five mixed window examples now check their surface. |

These tests use local builds. They do not verify a store install, encrypted storage or identical SQL syntax across older operating systems.

## Advanced grid verification

Open **Display → Advanced data grid** in the [desktop gallery](../examples/gallery/file_grid.blood) or choose **Advanced data grid** in the [WASM gallery](gallery/index.html#advanced-grid). The example loads 1,000 files, 25 per page. Edits stay in memory.

1. Drag **File** past the midpoint of **Type**. The first displayed column stays pinned. Drag a divider to resize. Double-click it or press Shift+Enter while it has focus to fit the column. Press Enter on the divider to restore default widths. Use Alt or Option with Left and Right on a header to reorder by keyboard.
2. Scroll sideways with the track, a trackpad or Shift and the wheel. Home and End on a cell go to the first and last displayed columns. When the viewport would have less than 68 points free, the grid reduces the number of pinned columns.
3. Double-click a name or size, or use Enter or F2. Enter saves, Escape discards. Try a non-number in **KB**. The field keeps the draft and focus. Commit a valid value with the column sorted to follow the edited file. If a filter hides the result, focus returns to search.
4. Drag across cells or extend a selection with Shift and a click or arrow key. Ctrl/Cmd+A selects the page. Ctrl/Cmd+C requests tab-separated values from the entire selection, including cells outside the viewport. Checkboxes maintain a separate list across pages. Hold at the lower-right corner of the scrolling columns to extend the selection without moving the pointer. Release to stop.
5. Click **Type** and Shift-click **KB** twice. Each type now lists its largest files first. The arrows indicate direction and the numbers indicate priority. Another Shift-click removes **KB** from the order. Cmd/Ctrl-click and modified Enter or Space also work.
6. Clear the sort by Shift-clicking the remaining key through its cycle. Choose **Details**. Click the grip next to **Brief.pdf** to select its row. Drag it below **Costs.csv**, then return it with Alt/Option and Up. The checkbox state stays with the file. Sort again to hide the grips.
7. In manual order, scroll until **2025-12** pushes the pinned label away. Switch to **Compact** and check that the leading record stays in view. See the grouped files on [Windows](images/grid-sections-windows.png) and [Mac M1 Pro](images/grid-sections-macos.png).

![Traditional Chinese grid sorted by type and size on Windows](images/grid-sorted-windows.png)

The [M1 Pro rendering](images/grid-sorted-macos.png) shows the same records in the same order. See the [implementation guide](advanced-grid.md) for the data model, resizing policy and context menu contract.

`GridModel` keeps source indexes until `replace`. Use `column_at(slot)` and `column_slot(col)` to map between display order and source order. Save and restore the layout with `column_settings()` and `restore_columns(settings)`. Set `GridColumn.editable` per column. The layout and selection options default to the previous fit-to-width behaviour. A visible horizontal track adds 14 points to the height.

The [desktop host](../examples/gallery/main.blood) handles `.Copy(text)` through `App.copy_text`. The [browser host](live/blood/host.js) supplies the same selection to the browser's copy event. It does not request clipboard read permission. TSV quoting preserves tabs, line breaks and doubled quotes. Treat values as text when importing untrusted data into spreadsheet software.

| Exercise | Evidence |
| --- | --- |
| Keep the header and frozen cells aligned, clip hit targets and focus the last column in a narrow viewport | [Layout tests](../pkg/dracula/grid_layout_tests.blood) and [20,000-row scene](../pkg/dracula/advanced_grid_tests.blood) |
| Preserve source indexes through row and column reordering, resizing, filtering and editing | [Model tests](../pkg/dracula/grid_range_tests.blood), [editor tests](../pkg/dracula/grid_edit_tests.blood) and [gallery state](../examples/gallery/gallery_tests.blood) |
| Fit a column across filtered pages, keep fixed slots, resize through overflow and restore a saved layout by ID | [Resize and fit](../pkg/dracula/grid_widths_tests.blood) and [settings round trips](../pkg/dracula/grid_settings_tests.blood) |
| Draw a button inside a cell, keep editors and frozen columns working and render only visible cells | [Custom view tests](../pkg/dracula/grid_custom_tests.blood) |
| Size rows by content, pin and translate groups, skip hidden controls and navigate through partial rows | [Row geometry](../pkg/dracula/grid_heights_tests.blood), [narrow and wide layouts](../examples/gallery/gallery_tests.blood) and [three-language Chrome tests](../web/gallery/focus_test.py) |
| Drag or move a row by keyboard, scroll while holding a grip, cancel and restore manual order after a sort | [Native events and permutations](../pkg/dracula/grid_move_tests.blood) and [browser interactions](../web/gallery/focus_test.py) |
| Sort by several keys, then edit a sort value | [Native priorities and gestures](../pkg/dracula/grid_sort_tests.blood) and [three-language browser checks](../web/gallery/focus_test.py) |
| Hold a drag after its origin leaves the viewport, including RTL, reverse and cancel | [Timed gesture tests](../pkg/dracula/grid_drag_tests.blood). One mouse move in Chrome reached both scroll limits and copied 25 rows across four columns. |
| Select a full row or page and preserve a block on secondary click | [Real Blood scene events](../pkg/dracula/grid_context_tests.blood). The application supplies any menu. |
| Check drag, Shift-click, keyboard extension and exact copy payloads without changing the system clipboard | [Native events](../pkg/dracula/grid_selection_tests.blood), [WASM](../web/gallery/smoke.mjs) and [Chrome](../web/gallery/focus_test.py) |

Windows x64 and macOS on M1 Pro passed the native scene tests and rendered the Traditional Chinese [offscreen preview](../examples/gallery/grid_preview.blood) with platform fonts. Chrome passed the [gallery checks](../web/gallery/focus_test.py) on both hosts in light and dark modes with mouse and emulated touch input. The tests compare canvas and HTML fonts after live locale changes and check button centering from 1× through 3×. The full native suite passed 284 tests on each desktop and 281 in Ubuntu under WSL, with platform-specific skips. These checks do not establish screen-reader behaviour or physical touch hardware support.

Run the checks from a checkout with the pinned Blood toolchain. The last command produces `grid.png`, `grid-sorted.png`, `grid-sections.png` and `grid-sticky.png` in the working directory.

```sh
blood test --engine native --frozen
node web/gallery/smoke.mjs
python web/gallery/focus_test.py
cd examples/gallery
blood build gallery.grid_preview.main --dev --frozen -o gridview
./gridview
```
