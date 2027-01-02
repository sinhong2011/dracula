# Use Dracula as a Blood dependency

[Back to Dracula](../README.md) · [Vendoring with the CLI](adoption.en.md) · [繁體中文](adoption.md)

Use this route if you already have a Blood app and want Blood to manage updates in `package.lock`. Choose either a Git dependency or a local copy of `pkg/dracula` in a workspace. Adding both gives Blood two packages with the same name.

The v0.7.0 CLI kit works as released. For Git dependencies, pin [72b3833](https://github.com/sinhong2011/dracula/commit/72b38338afcd1ce13d7ec2d7e9a317c7af54e70b) or a later compatible revision. This includes the activation capability fix and avoids a Windows link error with Blood 0.0.30 and Clang 21. The Windows SDK’s wide-character header pulled unused inline assembly into the tagged WinUI adapter. For the source checkout and Blood 0.0.30, follow the [migration guide](blood-0.0.30.md).

## Existing desktop app

With Blood 0.0.30, check that your app already declares these UI dependencies. The desktop UI calls native code, and Blood checks permissions in the consuming app.

```blood
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

Run this from the directory containing your app’s `package.blood`.

```sh
blood pkg add github:sinhong2011/dracula@72b38338afcd1ce13d7ec2d7e9a317c7af54e70b --path=pkg/dracula --allow-ffi
blood check --frozen
```

## New package without UI permissions

Use `blood new demo`, then add the following `deps` field to the `Package` in `demo/package.blood`. Keep the entry and package name. Run `blood pkg lock` and `blood pkg fetch` in `demo`, review the lockfile and commit it.

```blood
deps: [
    Dep { name: "dracula", source: .Git { url: "https://github.com/sinhong2011/dracula.git", rev: "72b38338afcd1ce13d7ec2d7e9a317c7af54e70b", path: "pkg/dracula" }, allow_ffi: true }
    Dep { name: "ui.app", source: .Blood, allow_ffi: true }
    Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
]
```

Try the [counter](../README.md#a-window-in-blood) in `main.blood` with `namespace demo`. Use `blood build demo.main --frozen -o demo.exe` on Windows or `blood build demo.main --frozen -o demo` on macOS.

To add the separate Windows and macOS tray package, use `blood pkg add github:sinhong2011/dracula@72b38338afcd1ce13d7ec2d7e9a317c7af54e70b --path=pkg/dracula_tray --name=dracula.tray --allow-ffi`. See the [tray example](../examples/traydemo/main.blood) for the required host and event polling.

In v0.7.0, `dracula.tray`, `dracula.web`, `dracula.watch` and [`dracula.sqlite`](sqlite.md) depend on the `dracula` core. For local sources, include `pkg/dracula` in the same workspace and keep all packages on the same revision. See [service plugins](services.md) for installation and a runnable example. The commands above use the v0.7.0 package layout.

For single-instance launch forwarding, use `dracula add activation` in a managed v0.7.0 project. Direct Git consumers of `dracula.activation` need the [manifest fix on main and explicit Env grants](activation.md#blood-manifests). Use the same revision for the core and plugins.

To upgrade, change the Git revision in your manifest, run `blood pkg lock` and `blood pkg fetch`, then run your native tests. The CLI’s `sync` and `update` commands apply to vendored projects only.
