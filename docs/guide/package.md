# Add a Git dependency

> Pin Dracula v0.6.0 in a Blood desktop app and track updates in package.lock.

These instructions use Blood 0.0.30 and Dracula v0.6.0. When upgrading, set `toolchain: "0.0.30"` in `workspace.blood` and review the [migration guide](https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/blood-0.0.30.md).

Choose this route to let Blood fetch Dracula. If you prefer to keep the framework source in your workspace, [use the CLI to copy it](https://sinhong2011.github.io/dracula/guide/adoption). Combining both methods creates two packages named `dracula`.

## Check native permissions

Blood 0.0.30 checks native calls and callbacks in the app that uses the UI. In `package.blood`, merge these entries into `deps`. Keep any permissions your app already uses.

```blood
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## Add Dracula

Run these commands in the directory containing `package.blood`.

```sh
blood pkg add github:sinhong2011/dracula@v0.6.0 --path=pkg/dracula --allow-ffi
blood check --frozen
```

Review and commit `package.blood` and `package.lock` together. The lockfile pins the revision for other developers and CI.

## Upgrade

Change the Git tag in `package.blood`, then refresh the lockfile and run your native tests.

```sh
blood pkg update
blood pkg fetch
blood test --engine native --frozen
```

See the [full package guide](https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/package.md) for a complete manifest, a counter example and the optional tray package.
