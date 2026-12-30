# Add update controls to a Blood window

The [updates example](../examples/updates/main.blood) checks in the background when the window opens and when the user chooses **Check for updates**. Set `CHECK_ON_START` to `false` for manual checks only. It shows the offered version, lets the user select **Later** or **Install and restart**, and displays download progress. Try the language picker and dark mode while a request runs. There is one update session per process.

## Start from the template

From a checkout of `main` in PowerShell 7, run the following commands.

```powershell
./dracula.ps1 new ../UpdateDemo --template updates
Set-Location ../UpdateDemo
./dracula.ps1 run
```

A development build has no companion executable. The example reports that the updater is unavailable. To exercise real updates, [configure `dracula.updates.json` and the signing key](updates.md) and build with `./dracula.ps1 package --updates`. Start the application from the extracted or installed package in a writable location.

For an existing managed application, run `./dracula.ps1 add updates --project ../MyApp` from the framework checkout. The package provides the [Blood client](../pkg/dracula_updates/updates.blood). Your application supplies the controls and decides when to check and restart.

## Connect the event loop

1. Provide `dracula.updates.Host` alongside `ui.WindowHost` and call the update functions on the UI thread. Defer `dracula.updates.close()` at shutdown.
2. Call `dracula.updates.ready()` once after the first successful window frame. Do this in every version, including the original installation. An ordinary launch returns false. A launch under the updater uses a one-time challenge to confirm that the app opened. The updater uses a dedicated inherited pipe so startup logs can use standard output.
3. When the user asks for a check, call `dracula.updates.check()`. The call returns immediately after starting the helper. A false result means the helper is missing, the platform is unsupported, another operation is active or the process could not start.
4. Poll `dracula.updates.poll()` on a regular native tick. The example uses a 50 ms idle interval and drains up to 16 messages per turn. Request a redraw when the model changes.
5. After the user confirms an offered version, save their work and call `dracula.updates.install(version)`. Pass exactly the version from `.Available`. The helper checks the offer again and handles download and verification outside the UI process.

| Event | What the app should do |
| --- | --- |
| `.None` | Stop polling for this turn. Keep pumping native events. |
| `.Current` | Indicate that no newer version was found. |
| `.Available(version)` | Show the version and wait for a decision. **Later** can simply dismiss the offer. |
| `.Blocked(version)` | Skip this offer. The helper remembers a failed launch and does not retry that version or earlier ones. |
| `.Progress(percent)` | Update the progress bar. The range is 0 to 100. Keep the process running at 100. |
| `.Restart` | Exit normally and promptly. The helper waits for the parent process to exit before replacing files and reopening the app. |
| `.Error(code)` | Show a failure and allow a later retry. A missing terminal response yields `helper`. An invalid message yields `protocol`. |

The client launches only `DraculaUpdater.exe` beside the Windows executable or `Contents/Helpers/DraculaUpdater` inside the macOS app bundle. Keep the companion with the app. The UI passes a version and its own process ID for installation. Neither a web page nor a model-generated reply should choose the helper, feed, verification key or installation directory.

[Native transport](../pkg/dracula_updates/updates.c) · [Protocol tests](../pkg/dracula_updates/updates_tests.blood) · [Complete event loop](../examples/updates/main.blood)
