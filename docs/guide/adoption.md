# Add to an existing app

> Copy Dracula into your workspace while keeping your build scripts and event loop.

Use [the native v0.7.0 CLI](https://sinhong2011.github.io/dracula/guide/installation) with Blood 0.0.30 to copy Dracula into your workspace. To let Blood manage Dracula in `package.lock`, follow the [Git dependency guide](https://sinhong2011.github.io/dracula/guide/package).

## Prepare the workspace

Open a terminal in the app directory containing both `workspace.blood` and `package.blood`. The commands below use `.` to select that directory.

Add `pkg/dracula` to `workspace.blood`, keeping all existing members. A workspace with one app at the root looks like this.

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.30"
}
```

Merge these entries into `deps` in `package.blood`. Update permissions on existing entries to avoid duplicates.

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## Copy and verify

Run `adopt` once in the app directory.

```sh
dracula adopt .
```

The CLI copies the source into `pkg/dracula` and records file hashes in `dracula.lock`. It stops if either already exists. Build native dependencies as usual, then run the checks in the same directory.

```sh
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

Run your usual release build. Review and commit both manifests, the copied source, `package.lock` and `dracula.lock`.

## Add project instructions for coding agents

Optionally add `.agents/skills/dracula/SKILL.md` and `llms.txt` to the app. This command preserves existing files. Read the full offline reference with `dracula docs --full`.

```sh
dracula skills install
```

## Update the local copy

Install the desired version of the CLI, then run this command in the app directory. `sync` uses the sources bundled with that CLI.

```sh
dracula sync .
```

If `sync` reports local changes, review them before retrying. Repeat the app checks above. The [full adoption guide](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/adoption.en.md) covers tray menus, keyboard focus and custom event loops.
