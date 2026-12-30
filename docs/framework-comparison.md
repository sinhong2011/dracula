# Dracula desktop and embedding capabilities

This comparison covers the source checkout. Check the [release notes](https://github.com/sinhong2011/dracula/releases) before relying on an installed CLI. These are developer tasks and the evidence available in this repository. They do not measure execution speed across frameworks.

| Developer task | Dracula today | What remains to match the reference |
| --- | --- | --- |
| Mix native controls and a web frontend in one window | [Shared counter](bridge.md) runs a developer-supplied inline page. The app owns the state and receives calls. An [AI reply](genui.md) has a separate, script-disabled host. | [MyGo hybrid apps](https://github.com/egoist/mygo) can use a complete frontend toolchain. Dracula still needs an asset pipeline for multi-file web apps and development-time frontend refresh. |
| Use a typed client | [Blood records](../examples/bridge/contract.blood) and a list of public operations generate [native dispatch and TypeScript](bridge.md#share-types-between-blood-and-typescript). The compiler checks handler types. Both sides validate nested records, lists and nullable values at runtime. | [MyGo bindings](https://github.com/egoist/mygo/blob/main/docs/bindings.md) support a wider set of native types. Dracula reads a dedicated file and requires an explicit mapping for each method. |
| Stream results and input | [Streams](bridge.md#stream-records-and-cancel-work) support typed chunks, iterable sources, one outstanding item per request, a final result, AbortSignal and cancellation on early iterator exit or page replacement. | [MyGo channels and sources](https://github.com/egoist/mygo/blob/main/docs/bindings.md#channels) support multiple parameters and a context for canceling underlying operations. Dracula supports one source and one output channel per stream. Work advances cooperatively on the UI thread. Background work launched separately still needs application-managed cancellation. |
| Browse and edit records | [Data grid](reference/advanced-grid.md) supports virtual rows, resizing, sorting, search, filters, pagination and multi-selection. | [MyGo Table](https://github.com/egoist/mygo/blob/main/docs/ui/table.md) also covers horizontal scrolling, frozen and reordered columns, cell editing and rectangular selections. |
| Share system integrations | Managed applications can opt into [tray](../pkg/dracula_tray) and [WebView](../pkg/dracula_web) packages. | [MyGo plugins](https://github.com/egoist/mygo/blob/main/docs/plugins.md) cover a wider set of services. A common registration API, capability checks and reusable adapters would let an app install services without hand-written lifecycle code. |
| Iterate on a running application | [Dev mode](../tools/watch.ps1) regenerates v2 bindings and restarts successful builds. The last running app survives build failures. | [NSH development](https://nsh.dev/docs/dev-server-and-debugging/) supports live updates to a running frontend. Verify that changing a view can preserve input, scroll and application state. |
| Deliver and update an app | [Packaging](../tools/package.ps1) creates per-platform archives with checksums. Windows web apps include a loader and notices. macOS bundles use ad hoc signing. | [MyGo distribution](https://github.com/egoist/mygo/blob/main/docs/distribution.md) and [updates](https://github.com/egoist/mygo/blob/main/docs/updates.md) include installer, signing and authenticated update workflows. Dracula still needs production signing, notarization, update verification and recovery. |
| Embed a view in an existing app | Windows and macOS desktop hosts are exercised. Browser demonstrations use Blood WASM. | [NSH embeds](https://nsh.dev/docs/platforms/) also cover mobile and existing host apps. Linux WebView, mobile runners and embeddable host SDKs need independent platform builds and tests. |
| Load optional features at runtime | Current package installation changes the sources used at build time. | [NSH extension packages](https://nsh.dev/docs/extensions/) offer a signed runtime extension model. Loading, unloading, version compatibility and rollback require separate validation. |

## Evidence to collect for each capability

Use a small consumer project to exercise the public API. Check failure paths alongside successful calls. For Windows x64 and Apple silicon, test both development builds and the extracted shipping artifact where packaging matters. Keep screenshots, event traces or functional assertions appropriate to the change. A browser preview alone cannot establish native host behaviour.

The [bridge test guide](bridge.md#check-the-integration) covers the first three rows. UI behaviour is exercised in the [native gallery](../examples/gallery/gallery_tests.blood) and [browser interactions](../web/gallery/focus_test.py). [Source adoption tests](../tools/web_add_tests.ps1) cover existing applications and preservation of local edits.

### Bridge v2 verification

| Check | Windows x64 | macOS on M1 Pro |
| --- | --- | --- |
| Install a local toolkit archive, create an offline bridge project, verify bindings and run Blood check and lint | Passed | Passed |
| Change a native return type and require a compiler error at the generated call site | Passed | Passed |
| Run the [extracted sample](../tools/bridge_smoke.ps1) with a compiled TypeScript client, Unicode, lists of records, nullable fields, invalid inputs, oversized replies and native events | Passed with WebView2 | Passed with WebKit and strict verification of the ad hoc signature |
| [Watch](../tools/bridge_watch_tests.ps1) the contract and manifest, then recover from malformed edits | Three builds, no duplicates | Three builds, no duplicates |
| Start the [counter page](../examples/bridge/smoke.blood), stop at one, restart and increment once more | Finished at seven | Finished at seven |
| Cancel one of two streams, abort a pending read, echo typed records and reject malformed input or output | Passed | Passed |
| Replace a document and close a live view with one unacknowledged chunk each | Zero jobs after both transitions | Zero jobs after both transitions |
| Fill the inbox and enqueue another 32 cancellations | FIFO order preserved | FIFO order preserved |

The macOS host logged a sandbox extension warning for the temporary extraction path. The app completed the acknowledgement exchange and exited successfully. This exercise covers local archives. Distribution signing, notarization and installation on a clean end-user machine remain separate checks.
