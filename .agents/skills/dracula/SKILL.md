---
name: dracula
description: Build, extend, debug and test Dracula desktop applications written in Blood. Use for Dracula components, window and tray lifecycles, localization, native and WebUI integration, workspace upgrades and packaging.
---

# Developing a Dracula app

Identify the workspace containing `workspace.blood`. A scaffolded app has `app/package.blood`. Adopted projects may define the entry at the root. Check the toolchain pin and the actual dependencies before using an API. In the framework checkout, consult `examples/` and run the local executable. In a generated project use the installed `dracula` executable.

## Find the right API

Read the local `llms.txt` index or use `dracula docs`. Choose the component's individual Markdown page for its signature, example and release availability. The full offline reference is available through `dracula docs --full`. For an API newer than the published version, verify the signature in `pkg/dracula` or the project's pinned source. Keep user changes to vendored packages intact.

## Implement and verify

- For changes to a view, follow the model and action handling in the existing app. Keep stable widget IDs across renders. Scope loading and focus to the affected item. Check keyboard navigation and reduced motion.
- Follow the existing locale and palette. Keep English, Traditional Chinese and Simplified Chinese strings together, including tray labels. Let the system resolve font fallback.
- Use Title, Heading, Body, Label or Caption from `TextRole`. Choose emphasis separately with `TextTone`. See `docs/typography.md` for the matching WebUI tokens and WinUI 3 styles. Keep theme colors and font metrics when switching native glass.
- When the package includes `Theme`, use `app.use_theme(.Light)`, `.Dark` or `.Darcula` and derive colors with `app.theme().palette(lang)`. Pass the same theme to WebUI. The older `palette(dark, lang)` keeps the violet colors.
- For mixed macOS UI, reserve space for the native toolbar. After layout sync `GlassLayers` first, call `bar.sync_window(mut runner, ui.app.MAIN)` or `bar.sync_scene(win.host_handle(), scene, win.ui_scale())`, then route `bar.pop(host)` actions through the app's update function. Keep a Blood toolbar for unavailable hosts. Use `bar.sync(host)` only when there are no overlays.
- For [Blood overlays over AppKit](../../../docs/native-glass.md#blood-overlays-and-the-appkit-toolbar), put padding on content inside a full-window stack so the backdrop reaches the edges. The toolbar stays between the page and overlay views. Dismiss and dialog backdrops block the stack, including direct AppKit actions and focus. Passive tooltips pass clicks through. Leave unrelated actions available for local popups.
- For native material behind Blood controls, use `glass_panel` or `glass_button` with unique slots and transparent ancestors. Call `GlassLayers.sync` after each frame. Use slot zero for solid fallback and clear the layers when disabled. See `docs/native-glass.md`.
- For optional [WinUI 3 controls](../../../docs/native-winui.md) on Windows 11 x64, keep one `WinUI` per window. Pair stable `winui_slot` IDs with `WinUIItem` values and route `pop()` events to the model. Build the Blood host and ABI 2 adapter together. Deploy the DLL and XAML beside the executable as described in `sdk/winui/BUILD.md`. Provide Blood controls for unavailable or mismatched adapters and failed batches.
- Keep islands mounted and call `WinUI.sync` after layout during [Blood overlays](../../../docs/native-winui.md#overlay-input-and-focus). A menu or dialog blocks its stack. Partial hits intercept only covered points. Fully blocked islands relinquish focus. Passive tooltips pass input through. Manage Blood sibling focus and shortcuts separately. Call `clear()` on disable or teardown.
- Opt into desktop services with `dracula add activation` for second launches, files and URLs, `dracula add system` for credentials and permissions, or `dracula add net` for HTTP and WebSockets. Validate incoming routes before changing the model. Keep credentials in native code. Cancel outstanding jobs when leaving a view and close the activation host on exit.
- Use `dracula add` to enable packages in managed projects. Review the manifest and lockfile diff. A shared `pkg/*` member already includes the feature directory.
- Treat generated or remote HTML as untrusted. Reserve `AppPage.trusted` and privileged bridge methods for bundled application code. Check the contract and assets after changes.
- Start with `dracula check` and `dracula lint`. In generated apps use `dracula test app --vm -k TEXT` for a pure test. Run `dracula test` for host effects and before shipping. Check live platform behavior on the target OS when a change involves native input, WebViews or the tray.
- Use `dracula build --profile` to separate compile time from link time. Prefer `dracula cache clean --dry-run` when investigating cache use.
