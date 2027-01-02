# Desktop services

> Handle launches, store credentials and cancel background transfers in a Blood app.

Run these commands in a managed project. Add only the packages your app needs. Blood 0.0.30 checks the FFI grants in your manifest. The [Dracula test runs](https://github.com/sinhong2011/dracula/actions/workflows/blood.yml) cover Windows x64 and Apple silicon.

```sh
dracula add activation
dracula add system
dracula add net
dracula check
```

For v0.7.0 use `dracula add activation`. A direct Git dependency on `dracula.activation` needs the [manifest fix on main and explicit `.Env` grants](https://github.com/sinhong2011/dracula/blob/main/docs/activation.md#blood-manifests).

## One window for files and links

Call `start` before opening the window. A second launch forwards its arguments and returns `.Forwarded`. Only the primary process should open the window, poll for events and call `close()` on exit. Give the app the `.Env` capability when reading the command line.

```blood
fn begin() -> dracula.activation.Status needs { std.sys.Env, dracula.activation.Host } {
    dracula.activation.start("org.example.notes")
}
```

Set a stable bundle identifier. The Windows installer adds an Open With handler and a per-user URL scheme. On macOS the app bundle declares both types. Validate every path and route before using it. [Activation API and limits](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/activation.md)

```sh
dracula package --installer --scheme mynotes --file-ext mynote
```

## Credentials and permissions

Keep tokens in Windows Credential Manager or macOS Keychain. Check `permission` before requesting access in response to a user action. Handle denied, pending and unsupported states explicitly. On Mac supply purpose strings for camera and microphone when packaging. [System API](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/system.md)

```blood
fn camera() -> dracula.system.Access needs { dracula.system.Host } {
    dracula.system.permission(.Camera)
}
```

```sh
dracula package --camera-usage "Scan notes" --microphone-usage "Record voice notes"
```

## Background HTTP and WebSockets

Start a job once. Keep it in your model and poll a few events per frame. Call `cancel()` when the user stops or leaves the view, and `close()` after completion. The [network guide](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/network.md) covers headers, timeouts, queue limits and binary messages.

```blood
fn connect(url: str) -> Option<dracula.net.Job> needs { dracula.net.Host } {
    dracula.net.websocket(url)
}
```

On Linux, launch forwarding is available. Network jobs return `.None`, system services return an unavailable or unsupported status and packaging does not register these handlers.
