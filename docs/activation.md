# One running instance, deep links and file associations

An installed notes app can receive `draculanotes://today` or a double-click on a `.dnote` file in its existing window. The [Blood activation package](../pkg/dracula_activation/activation.blood) forwards each subsequent launch to the primary process, including launches with no arguments.

## Add activation

In a managed app, run `dracula add activation`. The CLI copies a local workspace member. It gives that member no host permissions of its own. If your app provides `std.sys.SystemEnv` to read command-line arguments with `start`, include `.Env` in the app’s `caps`. Use `start_with` to supply arguments yourself. For a source checkout or Git dependency, see [Blood manifests](#blood-manifests).

Start once on the main thread, before opening a window. Use a stable ID, typically your bundle identifier. The example leaves window creation and message routing to your app.

```blood
pub fn main() -> u8 {
    provide { std.sys.SystemEnv, dracula.activation.Host } {
        match dracula.activation.start("org.example.draculanotes") {
            .Forwarded => 0u8
            .Primary => {
                defer dracula.activation.close()
                run_window()
            }
            .Invalid | .Busy | .Unavailable => 2u8
        }
    }
}
```

Give `run_window` the `dracula.activation.Host` capability. Drain the queue on regular UI ticks, including while the window is hidden. Use a bounded idle timeout so arrivals are noticed. Forward approved actions to the same model that handles menu and toolbar messages.

```blood
while dracula.activation.poll() is .Some(event) {
    match event.kind {
        .Launch => show_window(event.arguments.view_of())
        .DeepLink => {
            if event.arguments[0] == "draculanotes://today" { show_today() }
        }
        .File => confirm_open(event.arguments[0])
    }
}
```

- **Launch** carries the original argument vector without the executable name. An empty vector can mean the user wants to bring an existing window forward. Relative paths refer to the sender's working directory. Resolve them before calling `start_with(id, args)` if required.
- **DeepLink** carries a single URL. Match an allowed scheme and route, then validate any decoded values before taking action.
- **File** carries a single absolute path. Check the extension, file type and user intent before opening it. Multiple files from Finder arrive as separate events.

The initial process queues its own launch too. macOS can deliver additional Finder events after an initial empty launch. Only `.Primary` should open the application. `.Forwarded` means queued for delivery. The receiver may still choose to reject the operation. `.Busy` indicates contention, a full channel or repeated initialization. `.Invalid` means malformed input. `.Unavailable` means the host could not establish a channel. Treat these as errors to avoid creating a second primary.

## Register the app

Run this in the project directory with the v0.7 CLI on Windows or macOS.

```sh
dracula package --installer --scheme draculanotes --file-ext dnote
```

Windows registers the installed executable for the current user. The shell passes exactly two arguments, `--dracula-url` plus a URL or `--dracula-file` plus an absolute path. The application rejects extra arguments on these routes. File association registration lets the user choose a handler.

On macOS the CLI declares URL and document types in the app bundle. Launch the installed app through Finder to exercise Launch Services. The main thread installs AppKit Apple event handlers only for the event classes declared by this bundle. Use the regular AppKit event loop and avoid registering competing handlers. A command-line build can still receive the same two argument forms directly.

With the app open, follow `draculanotes://today`, then open a local `.dnote` with the app. Verify each action reaches the original window. Quit and repeat to test cold launch. For a direct test with a development build, start a second copy of the executable with `--dracula-url "draculanotes://today"`.

## Blood manifests

The v0.7.0 kit supports `dracula add activation`. The Git package at the v0.7.0 tag sets `caps: []`, which causes Blood 0.0.30 to reject `start` in a fetched package even when your app grants `.Env`. For a direct Git dependency, pin the [fixed revision](https://github.com/sinhong2011/dracula/commit/72b38338afcd1ce13d7ec2d7e9a317c7af54e70b) and commit the resulting `package.lock`. This revision also fixes the Windows build of the core package when fetched through Git.

Merge these entries into the consuming package, preserving its other capabilities and dependencies.

```blood
caps: [.Env]
deps: [
    Dep {
        name: "dracula.activation"
        source: .Git { url: "https://github.com/sinhong2011/dracula.git", rev: "72b38338afcd1ce13d7ec2d7e9a317c7af54e70b", path: "pkg/dracula_activation" }
        caps: [.Env]
        allow_ffi: true
    }
]
```

For a local checkout of `main`, include `pkg/dracula_activation` in the workspace and omit the `source` field. Keep both `.Env` grants. For either setup, run `blood pkg lock`, `blood pkg fetch` and `blood check --frozen`. Use only one copy of the package in your app.

## Limits and trust

Application IDs contain up to 72 ASCII letters, digits, dots and hyphens. Include at least one dot and put letters or digits on both sides of every separator. IDs are case-insensitive. Each frame holds at most 64 arguments and 8 KiB including separators. Use a file path to transfer larger content.

Windows uses a per-session shared queue restricted to the current user. Unix hosts use local datagrams in a private per-user directory. Linux supports process forwarding through this transport. The installer flags for OS-level associations target Windows and macOS. A local process running as the same user can submit events. Never pass a command line directly to a shell or treat delivery as authorization.

See the [Blood tests](../pkg/dracula_activation/activation_tests.blood) and the [cross-process probe](../tools/activation_test.c). The probe starts a second process, verifies forwarding at the frame limit and exercises recovery after an abrupt exit. Running it in an app bundle with both declarations additionally exercises the URL and file Apple event handlers.
