# Add a Git dependency

> Pin a Dracula revision in a Blood desktop app and track updates in package.lock.

With Blood 0.0.30, use [72b3833](https://github.com/sinhong2011/dracula/commit/72b38338afcd1ce13d7ec2d7e9a317c7af54e70b) or later for Git dependencies. This revision fixes Windows linking with Clang 21 and the [activation capability grant](https://sinhong2011.github.io/dracula/guide/desktop-services). The v0.7.0 CLI kit works as released. When upgrading, set `toolchain: "0.0.30"` in `workspace.blood` and review the [migration guide](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/blood-0.0.30.md).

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
blood pkg add github:sinhong2011/dracula@72b38338afcd1ce13d7ec2d7e9a317c7af54e70b --path=pkg/dracula --allow-ffi
blood check --frozen
```

Review and commit `package.blood` and `package.lock` together. The lockfile pins the revision for other developers and CI.

## Upgrade

Change the Git revision in `package.blood`, then refresh the lockfile and run your native tests.

```sh
blood pkg update
blood pkg fetch
blood test --engine native --frozen
```

See the [full package guide](https://github.com/sinhong2011/dracula/blob/main/docs/package.md) for a complete manifest, a counter example and the optional tray package.
