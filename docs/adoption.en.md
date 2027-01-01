# Add Dracula to an existing Blood app

[README](../README.md) · [繁體中文](adoption.md)

`adopt` copies Dracula into your workspace so you can keep your build scripts, native integrations, and event loop. Start with one feature, such as a settings panel, and run your existing tests before and after the change.

## 1. Configure the app

These examples use the [native CLI](blood-0.0.30.md), Blood 0.0.30 and an existing app named `MyApp`. The CLI expects `package.blood` and `workspace.blood` together at the app root. If your app lives in a workspace subdirectory, copy [pkg/dracula](../pkg/dracula) into the workspace manually and manage updates there.

Add `pkg/dracula` to `MyApp/workspace.blood`, keeping any existing members. For a single root package, use this layout.

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.30"
}
```

Merge these entries into `deps` in `MyApp/package.blood`. If you already use `ui` or `ui.app`, add the missing permissions to those entries. See the [starter manifest](../examples/starter/package.blood) for a complete example.

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

**Optional Windows tray and macOS menu bar support** requires the `pkg/dracula_tray` workspace member and the `dracula.tray` dependency from the [tray demo manifest](../examples/traydemo/package.blood). Append `--tray` to the adoption command below.

## 2. Install and verify

Run this once from the **MyApp directory**. The dot selects the current workspace.

```sh
dracula adopt .
```

The [installer](../cli/vendor.blood) adds the selected packages under `pkg/` and records their file hashes in `dracula.lock`. It stops if a target package or `dracula.lock` already exists. Your manifests and Blood lockfile stay untouched.

For coding agents, optionally run `dracula skills install` to add `.agents/skills/dracula/SKILL.md` and `llms.txt`. This preserves existing files. Build native dependencies as usual, then refresh Blood dependencies and run the checks in the same directory.

```sh
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

Review the `package.lock` changes and run your normal release build. Commit the workspace and package manifests, the copied sources, and both lockfiles.

## 3. Try one feature

- **Localized menus.** Use [`dracula.tr`](../pkg/dracula/i18n.blood) for built-in labels in English, Traditional Chinese, and Simplified Chinese. Keep user text unchanged. For the [tray plugin](../pkg/dracula_tray/tray.blood), close and reopen the icon with translated labels. Only hide the window if registration succeeds. On macOS, call the plugin on the main thread and keep the AppKit event loop running while hidden. A primary click restores the window. A right-click or Control-click opens the menu.
- **Keyboard focus.** For a panel that needs input immediately, use [`dracula.transition(base, .Pane, true)`](../pkg/dracula/motion.blood). It keeps the slide and skips the fade so the field can take focus on the first frame.
- **Custom event loops.** Call [`Pump.turn`](../pkg/dracula/pump.blood) after processing native timers and commands. Use `Pump.ordered()` when an editor needs to synchronize selection between individual input events.

## Update Dracula later

Install the CLI version you want and run the following command in **MyApp**. It uses the framework sources bundled with that CLI.

```sh
dracula sync .
```

On `main`, use `dracula add watch` or `dracula add web` in the app directory to add [service packages](services.md) after adoption. The installer updates the workspace and app manifest. When upgrading a workspace with an existing tray or WebView, sync all managed packages together so the adapters and core registry match.

`sync` reads the tray, web and watch choices from `dracula.lock` and updates only the managed packages and that lockfile. If it reports local edits or removed files, review the differences before retrying. When dependencies change, run `blood pkg lock` and `blood pkg fetch` in the app again. Review the lockfile and repeat the checks after each update.
