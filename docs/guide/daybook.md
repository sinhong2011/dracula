# Daybook with native UI

> Mix WinUI 3 controls or macOS Liquid Glass with a Blood planner and test what happens when a menu covers a native button.

Pick a date in the month calendar, set **45 min** and check off a task. Switch off the native controls in the sidebar. The week strip, focus time and completed tasks stay in sync because [Daybook](https://github.com/sinhong2011/dracula/tree/main/examples/daybook) keeps one Blood model.

**Available on `main`.** Daybook and these native integrations are newer than the [v0.6.0 packages](https://sinhong2011.github.io/dracula/guide/installation). The [calendar preview](https://sinhong2011.github.io/dracula/guide/components/calendar) runs in the browser. Try the desktop app to use the system controls.

## Run from source

Install Git and [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) on your PATH. On macOS install Xcode Command Line Tools with `xcode-select --install`. On Windows use the x64 Visual Studio C++ tools, Windows SDK and LLVM with Clang and `lld-link`.

```sh
git clone --branch main https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

Already have the checkout? Run just the last command from its root. Windows starts with Blood controls. On a supported Mac both native switches start on. Daybook uses local sample data and resets when you quit.

## Windows 11 x64 and WinUI 3

WinUI handles sidebar navigation, the month calendar, duration and theme buttons, and the appointment rows. Blood draws the week strip, tasks and filter menu.

[![Daybook in Traditional Chinese on Windows. The All items menu opens over the WinUI sidebar with October 14 selected in the calendar.](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png)](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png)

Screenshots · Windows 11 · [Light](https://sinhong2011.github.io/dracula/images/daybook-winui.png) · [Dark](https://sinhong2011.github.io/dracula/images/daybook-winui-dark.png)

### Build the adapter

1. Install **Windows App Runtime 1.8 x64** and the Windows SDK with C++/WinRT. Unpack the NuGet package `Microsoft.Web.WebView2` version `1.0.3650.58` for its metadata.
2. In the **x64 Native Tools Command Prompt** at the checkout root, follow the [path setup](https://github.com/sinhong2011/dracula/blob/main/sdk/winui/BUILD.md#generate-headers-and-build). Set `RUNTIME` to the x64 runtime directory and `WEBVIEW` to the package's `lib\Microsoft.Web.WebView2.Core.winmd` file.
3. Build the adapter and executable into the same folder.

```text
set "OUT=%TEMP%\dracula-winui-x64"
blood run tools/build_winui.blood -- --out "%OUT%" ^
  --runtime "%RUNTIME%" --webview "%WEBVIEW%"
blood build daybook.main --release --frozen -o "%OUT%\Daybook.exe"
"%OUT%\Daybook.exe"
```

If **WinUI 3** is missing from the sidebar, check for `dracula_winui.dll` and `Dracula.Typography.xaml` beside the executable. Build the app and adapter together for **ABI 2**. Missing files, an incompatible adapter or an unsupported host leave the Blood controls available.

Press **F6** to enter the first native control, **Shift+F6** to enter the last and **Tab** to move between them. Press **F6** inside a native control to return to Blood.

### Follow a button click

The planner reserves a slot in the [duration row](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/pages.blood). Here is the 45-minute option on its own.

```blood
dracula.winui_slot(mut v, "minutes-45", 23, .Fill, .Fixed(36.0))
```

The [Windows adapter code](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/windows.blood) pairs that slot with an item derived from the current model `s`.

```blood
let item = dracula.WinUIItem {
    slot: 23, kind: .Button
    text: dracula.tr(s.lang, "45 min", "45 分鐘", "45 分钟")
    state: if s.minutes == 45 { 1 } else { 0 }
}
```

After layout, pass the items to `windows.sync`. A click produces `slot = 23` and `value = 1` through `windows.pop()`. Daybook sends `Msg.Duration(45)` to the same update function used by its Blood button. See the [four slot types](https://github.com/sinhong2011/dracula/blob/main/docs/native-winui.md#control-and-event-reference).

## macOS and Liquid Glass

Run `blood run daybook.main` on your Mac. The AppKit adapter is included. Try the two sidebar switches independently.

- **Glass surfaces** places native material behind the sidebar, calendar, buttons and schedule cards. Blood keeps drawing their text and handling input.
- **Native toolbar** gives search, language and appearance their own AppKit buttons. Turn both switches off to use Blood throughout.

[![Daybook on an M1 Pro in dark mode. The day summary overlaps the glass sidebar and the native toolbar sits at the top right.](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png)](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png)

Screenshots · Mac M1 Pro · [Light](https://sinhong2011.github.io/dracula/images/daybook-mac.png) · [Dark](https://sinhong2011.github.io/dracula/images/daybook-mac-dark.png)

macOS 26 and later use Liquid Glass. Earlier versions use vibrancy. **Reduce Transparency** selects an opaque surface. Keep the canvas and parent views transparent where the material should show through.

The [frame loop](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) syncs glass layers first, then the toolbar, then reads button actions. This excerpt assumes both switches are on.

```blood
let host = runner.window_handle(ui.app.MAIN)
let p = a.theme().palette(a.state.lang)
let bar = native_bar(a)
a.state.layers = panels.sync(mut runner, ui.app.MAIN, p) != .Unavailable
a.state.glass = bar.sync_window(mut runner, ui.app.MAIN) != .Unavailable
if a.state.glass && bar.pop(host) is .Some(id) && !covered(a.state) {
    let msg = match id {
        1 => Msg.Page(.Search)
        2 => Msg.Language
        _ => Msg.Cycle
    }
    let _ = runner.send(mut a, ui.app.MAIN, move msg, update)
}
```

Keep a Blood toolbar ready for windows with too little space. For a standalone scene, use [GlassBar.sync_scene](https://github.com/sinhong2011/dracula/blob/main/docs/native-glass.md#blood-overlays-and-the-appkit-toolbar).

## Check overlay behavior

On **Schedule**, try each [Blood overlay](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/overlays.blood) with native controls enabled.

| Open | Try | Screenshots |
| --- | --- | --- |
| **All items** | Click a calendar date outside the menu. The menu closes and the selected date stays the same. | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-menu.png) |
| **Day summary** (clock) | Click the language button. The popover closes and the language stays the same. | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-popover.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png) |
| **Reset day** (circular arrow) | Click outside the dialog. It stays open. Press **Escape** to cancel and return focus to the trigger. | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-dialog.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-dialog.png) |

Keep syncing while the overlay is open. Its backdrop covers the containing stack. Give the stack the full window and pad its children to cover the edges. A local overlay intercepts only its hit regions. A fully covered native control gives up focus. A passive tooltip lets clicks through.
