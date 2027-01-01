# Add update controls to a Blood window

The [updates example](../examples/updates/main.blood) checks on startup, once a day while open and whenever the user chooses **Check for updates**. People can browse signed release notes, skip a version, set a reminder or install and restart. Downloading requires confirmation. The controls support English, Traditional Chinese and Simplified Chinese, light and dark modes and [system fonts](system-fonts.md).

![Traditional Chinese update window with release history and three actions on Windows](images/updates-windows.png)

Compare the [M1 Pro window](images/updates-macos.png) and the [compact English layout](images/updates-compact.png).

## Start from the template

From a checkout of `main` in PowerShell 7, run the following commands.

```powershell
./dracula.ps1 new ../UpdateDemo --template updates
Set-Location ../UpdateDemo
./dracula.ps1 run
```

A development build has no companion executable. The example reports that the updater is unavailable. To exercise real updates, [configure `dracula.updates.json` and the signing key](updates.md) and build with `./dracula.ps1 package --updates`. Start the application from the extracted or installed package in a writable location.

For an existing managed application, run `./dracula.ps1 add updates --project ../MyApp` from the framework checkout. The package provides the [Blood client](../pkg/dracula_updates/updates.blood). Your application supplies the controls and decides when to check and restart.

## Preview without a feed

Run these commands in the generated project. The [preview](../examples/updates/preview.blood) uses local sample data. It needs no update helper, signing key or server.

```powershell
./dracula.ps1 fetch
$preview = if ($IsWindows) { 'update-preview.exe' } else { 'update-preview' }
blood build app.preview.main --dev --frozen -o $preview
& "./$preview"
```

The preview writes `app.png`, `updates-compact.png` and `updates-history.png` in the working directory. They show the current release, a 440 × 380 window and an older release. From a framework checkout use `updates.preview.main` as the entry point.

## Connect the event loop

1. Provide `dracula.updates.Host` alongside `ui.WindowHost` and call the update functions on the UI thread. Defer `dracula.updates.close()` at shutdown.
2. Call `dracula.updates.ready()` once after the first successful window frame. Do this in every version, including the original installation. An ordinary launch returns false. A launch under the updater uses a one-time challenge to confirm that the app opened. The updater uses a dedicated inherited pipe so startup logs can use standard output.
3. Call `dracula.updates.inspect(true)` for an automatic check or `dracula.updates.inspect()` for a manual one. Each request starts asynchronously. A false return means the request could not start. Check for a missing helper, an unsupported platform or another active operation. There is one session per process.
4. Drain `dracula.updates.poll_notice()` on native ticks. The example uses a 50 ms idle interval and processes up to 16 notices per turn. Redraw after a change.
5. After confirmation, save the user's work and call `dracula.updates.install(offer.version)`. The helper rechecks the exact version and verifies the download outside the UI process.

| [Notice](../pkg/dracula_updates/notice.blood) | What the app should do |
| --- | --- |
| `.None` | Stop polling for this turn. Keep pumping native events. |
| `.Current` | Indicate that no newer version was found. |
| `.Available(offer)` | Display `offer.version` and wait for a decision. When present, show `offer.notes` first, then `offer.history` in descending order. |
| `.Skipped(version)` | Suppress this automatic offer. Allow a manual check or undo. |
| `.Deferred(version, remaining)` | Schedule another check after the remaining seconds. |
| `.Saved` | Confirm a preference change. After undo, check again if requested. |
| `.Blocked(version)` | Skip this offer. The helper remembers a failed launch and does not retry that version or earlier ones. |
| `.Progress(percent)` | Update the progress bar. The range is 0 to 100. Keep the process running at 100. |
| `.Restart` | Exit normally and promptly. The helper waits for the parent process to exit before replacing files and reopening the app. |
| `.Error(code)` | Show a failure and allow a later retry. A missing terminal response yields `helper`. An invalid message yields `protocol`. |

The optional [changelog](updates.md#include-release-notes) supplies plain text. Without it, `notes` is empty and `history` is an empty list. Each `ReleaseNote` has `version` and `notes`. Older pages have their own scroll positions. Viewing one never changes the install target.

Existing applications can keep `check()` and `poll()` for a manual check with `Event.Available(version)`. Use the same polling API for the entire operation. Both APIs consume messages from the same helper.

## Remember a decision

- `dracula.updates.skip(offer.version)` skips that exact release on automatic checks.
- `dracula.updates.remind(offer.version)` pauses automatic offers for 24 hours. An optional second argument sets the delay from 1 through 2,592,000 seconds.
- `dracula.updates.reset_preferences()` clears the decision, even offline. It preserves the record of a failed launch.

Each operation returns whether it started. Wait for `.Saved` before indicating success or quitting. The helper stores one decision per user, app ID, installation path and channel. A new decision replaces the previous one. Newer releases remain eligible. A manual check can revisit a skipped or deferred offer. Both types of checks respect rollback protection.

## Schedule automatic checks

Create a [Schedule](../pkg/dracula_updates/schedule.blood) with `dracula.updates.Schedule.new()` for daily checks. Call `schedule.arm(runner.now_ns())` at startup and after starting a request. After saving a reminder or receiving `.Deferred`, pass the delay or remaining seconds as the second argument. The earlier of the reminder and periodic check wins.

Call `schedule.take_due(runner.now_ns())` only while idle. It consumes the deadline once. Start an automatic check when it returns true. An open offer, active operation or pending user action takes priority.

Setting `CHECK_ON_START` to `false` disables startup and daily checks in the example. A reminder requested in the open window can still fire. No check runs while the app is closed. The next automatic check consults the saved expiry on disk.

## Keep control in the native app

The client launches only `DraculaUpdater.exe` beside the Windows executable or `Contents/Helpers/DraculaUpdater` inside the macOS app bundle. Keep the companion with the app. The UI passes a version and its own process ID for installation. Neither a web page nor a model-generated reply should choose the helper, feed, verification key or installation directory.

[Native transport](../pkg/dracula_updates/updates.c) · [Protocol tests](../pkg/dracula_updates/updates_tests.blood) · [Complete event loop](../examples/updates/main.blood)
