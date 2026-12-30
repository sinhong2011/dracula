# Add to an existing app

> Copy Dracula into your workspace while keeping your build scripts and event loop.

Use `adopt` to keep the framework source alongside your app. If you prefer Blood to fetch it, [add a Git dependency](https://sinhong2011.github.io/dracula/guide/package) instead.

## Prepare the workspace

This example uses PowerShell 7 and Blood 0.0.26. Place your `MyApp` folder beside the Dracula checkout. Check that `workspace.blood` and `package.blood` are both at the root of `MyApp`.

Add `pkg/dracula` to `workspace.blood`, keeping all existing members. A workspace with one app at the root looks like this.

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.26"
}
```

Merge these entries into `deps` in `package.blood`. Update permissions on existing entries to avoid duplicates.

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## Copy and verify

From the **Dracula checkout**, run this once.

```powershell
./dracula.ps1 adopt ../MyApp
```

The CLI copies the source into `pkg/dracula` and records file hashes in `dracula.lock`. It stops if either already exists. Build any native dependencies as usual, then switch to your app and run the checks.

```powershell
Set-Location -LiteralPath ../MyApp
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

Run your usual release build. Review and commit both manifests, the copied source, `package.lock` and `dracula.lock`.

## Update the local copy

From the Dracula checkout at the version you want, run the following command.

```powershell
./dracula.ps1 sync ../MyApp
```

If `sync` reports local changes, review them before retrying. Repeat the app checks above. The [full adoption guide](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.en.md) covers tray menus, keyboard focus and custom event loops.
