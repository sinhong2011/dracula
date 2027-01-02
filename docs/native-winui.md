# Mix WinUI 3 controls with Blood

Daybook can put a native Windows calendar beside a Blood planner. Pick a date in either view and both follow the same model. You can switch renderers while keeping the selected date, task status and draft text.

The optional adapter is available in the source tree after v0.6.0. It targets **Windows 11 x64** with **Windows App Runtime 1.8 x64** installed. The default Blood build works independently of these prerequisites. If you used the earlier adapter, rebuild **both the Blood executable and the DLL** for [ABI 2](#upgrade-and-fallback).

| Light | Dark |
| --- | --- |
| [![Native WinUI calendar and agenda in the English Blood planner](images/daybook-winui.png)](images/daybook-winui.png) | [![Native WinUI calendar and agenda in the Traditional Chinese Blood planner](images/daybook-winui-dark.png)](images/daybook-winui-dark.png) |

## Try Daybook

1. From the checkout root, run `blood run daybook.main` to try the portable layout.
2. Follow [Build the WinUI 3 adapter](../sdk/winui/BUILD.md) in an x64 Visual Studio developer prompt. Keep the same prompt open so `%OUT%` still points to the directory containing `dracula_winui.dll` and `Dracula.Typography.xaml`.
3. Build the executable **beside both files** and launch it.

```bat
blood build daybook.main --release --frozen -o "%OUT%\Daybook.exe"
"%OUT%\Daybook.exe"
```

When the adapter starts, Daybook enables **WinUI 3** in the sidebar. On **Schedule**, select a date, choose **45 min** and mark an **Up next** item complete. Try these three Blood overlays with WinUI still enabled.

| Open | Try | Expected result |
| --- | --- | --- |
| **All items** above the sidebar | Choose **Completed** or **To do**. Reopen the menu and click a calendar date outside it. | The filter updates tasks and agenda rows. The outside click closes the menu and leaves the date unchanged. |
| **Day summary** (clock) | Check progress and focus time. Press **Escape**, click **Done** or click outside. | The summary counts all five items across filters. Focus returns to the clock button. |
| **Reset day** (circular arrow) | Click the calendar behind the dialog. Press **Escape** or choose **Cancel** to keep your changes. | Outside clicks leave the dialog open. Confirming **Reset day** clears all checks, restores **All items** and sets focus time to 30 minutes. |

Turn **WinUI 3** off to compare the Blood controls. The checkbox itself stays in Blood. Change the language or switch between [Light, Dark and Darcula](themes.md) to see both parts of the window update.

Press **F6** from Blood to enter the first enabled island or **Shift+F6** to enter the last. **Tab** and **Shift+Tab** move through native controls in layout order. Leaving either end returns focus to Blood. Press **F6** inside an island to return directly.

| WinUI 3 when enabled | Always drawn by Blood |
| --- | --- |
| Sidebar navigation, month calendar, appearance and duration buttons, visible agenda rows | Window layout, toolbar, WinUI checkbox, filter menu, summary, reset dialog, week strip, task list, chat, review and search |

The calendar uses Blood for dates before 1601. The Windows adapter hosts complete XAML controls in child windows. Each one handles its own input, keyboard focus and accessibility. On macOS, [Glass surfaces](native-glass.md) puts AppKit material **behind** Blood controls. The optional AppKit toolbar has its own native buttons.

## Reserve a slot and handle its event

Use the [Daybook package permissions](../examples/daybook/package.blood) for `dracula`, `ui` and `ui.app`. Keep one `dracula.WinUI.new()` per window on the UI thread. The following excerpts use Daybook's `Model`, `Msg.Cycle` and `update` to show a single theme button.

In `draw`, reserve a leaf for the native control only when enabled. Provide a normal Blood action in the other branch. A slot reserves space and draws no content by itself.

```blood
let p = a.theme().palette(a.state.lang)
let title = dracula.tr(p.lang, "Next theme", "下一個主題", "下一个主题")
if a.state.winui {
    dracula.winui_slot(mut v, "cycle", 11, .Fixed(144.0), .Fixed(36.0))
} else {
    dracula.action(mut v, p, "cycle", title, .Plain, Msg.Cycle)
}
```

In `main`, include `dracula.WinUIHost` alongside `ui.WindowHost` in `provide`. After opening the runner and registering `defer runner.close()`, create `let windows = dracula.WinUI.new()` and register `defer windows.clear()`. Run this block after every successful `dracula.next`. The first probe schedules a redraw so the layout contains the slot before synchronization.

```blood
let host = runner.window_handle(ui.app.MAIN)
let available = windows.available(host)
let changed = false
if available != a.state.winui_available {
    a.state.winui_available = available
    a.state.winui = available
    changed = true
} else if a.state.winui {
    let p = a.theme().palette(a.state.lang)
    let title = dracula.tr(p.lang, "Next theme", "下一個主題", "下一个主题")
    let items: Vec<dracula.WinUIItem> = [
        dracula.WinUIItem { slot: 11, kind: .Button, text: title }
    ]
    if !windows.sync(mut runner, ui.app.MAIN, p, items.view_of()) {
        a.state.winui = false
        changed = true
    } else if windows.pop() is .Some(event) && event.slot == 11 && event.value == 1 {
        let _ = runner.send(mut a, ui.app.MAIN, Msg.Cycle, update)
        changed = true
    }
} else {
    windows.clear()
}
if changed { runner.invalidate_all(); runner.wake_now() }
```

See the full [frame loop](../examples/daybook/main.blood), [sidebar](../examples/daybook/view.blood), [planner](../examples/daybook/pages.blood) and [event mapping](../examples/daybook/windows.blood). For an existing scene use `windows.sync_scene(win.host_handle(), scene, win.ui_scale(), p, items.view_of())`. Pass the window's UI scale so scrolling and clipping stay aligned.

## Control and event reference

Each `WinUIItem` describes the current model. `windows.pop()` returns an optional `WinUIEvent { slot, value }`. Apply the matching message to the model and pass the updated state to the next frame.

| Kind | Input | Event value |
| --- | --- | --- |
| `.Sidebar` | `text` holds 1–32 nonblank labels separated by `\n`. `state` selects a zero-based row. Optional `note` holds one BMP icon glyph per row without separators. Optional `badges` supplies a count for each row. Zero hides the badge. | Zero-based index of the selected row. Zero is valid. |
| `.Calendar` | `text` is the accessible name. `state` is a valid date as `YYYYMMDD` from 16010101 to 99991231. Optional `levels` holds up to 31 workload values from 0 to 1, starting on day one of the selected month. | Selected date. Decode with `dracula.winui_date(event.value)` to get an optional `PlanDate`. |
| `.Button` | `text` is the label. Set `state` to 0 for normal, 1 for selected or 2 for disabled. | 1 on activation. Disabled buttons emit no action. |
| `.Agenda` | `text` is the title. `detail` and `note` supply the subtitle and time. Set `state` to 0 for open or 1 for complete. | 1 on activation. Toggle completion in your model. |

Assign stable, unique slots from 1 through 16,777,215 within each window. Keep the `0xd7` high byte free in other surface IDs. Provide a matching item for every visible slot. The limit is 64 visible islands per window. Keep each text field within 4,096 UTF-8 bytes and free of NUL characters. Use `item.valid()` to check inputs.

## Overlay input and focus

**Keep the islands mounted and continue calling `sync` while a Blood overlay is open.** The compositor shows each native control through a rounded opening in the Blood canvas. The overlay paints above that live content. On each frame, `sync` and `sync_scene` read Blood's current overlay hit rectangles, apply viewport clipping and UI scaling, and send the resulting regions to the adapter.

The containing stack sets the scope. Place a menu or `floating_panel` in a window-sized stack to cover the window, or in a smaller stack to leave the other panes usable. The panel can animate while the backdrop stays in place from the first frame. The standard panels release their input regions as soon as they close.

| Menu over the sidebar | Summary over the calendar | Reset dialog over native buttons |
| --- | --- | --- |
| [![Filter menu over WinUI navigation](images/daybook-winui-menu.png)](images/daybook-winui-menu.png) | [![Dark summary popup spanning the sidebar and planner](images/daybook-winui-popover.png)](images/daybook-winui-popover.png) | [![The light dialog dims both the WinUI and Blood controls](images/daybook-winui-dialog.png)](images/daybook-winui-dialog.png) |

Daybook uses the default dialog scrim. On a light panel above WinUI slots, Dracula adjusts that tint to even out the brightness across the two renderers. To supply a custom tint, set `PanelSpec.scrim`. Clicking empty space can clear the keyboard focus ring. Press **Tab** to return to **Cancel** or **Escape** to dismiss the dialog.

| Blood layer | Where input goes |
| --- | --- |
| `menu` or `floating_panel` with `.Dismiss(msg)` | The whole stack routes to Blood, including the transparent area that dismisses the popup. |
| `floating_panel` with `.Dialog` | The whole stack blocks underlying controls. An outside click leaves the dialog open. |
| `.Passive` panel with an action | Only the interactive area intercepts clicks. The rest of the panel lets them through. |
| Tooltip or other paint-only overlay with `blocks_input: false` | No input region. The underlying control remains usable. |

A partial overlap sends covered pointer positions to Blood. The uncovered part stays interactive and the island remains eligible for keyboard focus. When a blocking rectangle covers the island's entire visible clip, the adapter cancels its pointer capture, discards pending actions for that slot and returns any focus it held to Blood. **F6** and **Tab** skip fully blocked islands. The adapter restores input when the blocker closes and leaves focus with the app.

Manage focus among Blood siblings separately. Daybook marks the covered scopes with `v.describe(ui.DISABLED, "")`, suspends **Ctrl+K**, focuses the popup action and restores focus to its trigger on dismissal. See the [root stack](../examples/daybook/view.blood), [overlay controls](../examples/daybook/overlays.blood) and [message handlers](../examples/daybook/main.blood).

Keep native slots in the base layout. Slots declared inside overlays are skipped. An empty synchronized frame removes retired controls. Use `windows.clear()` when switching away from WinUI or closing a window.

## Upgrade and fallback

The [native interface](../pkg/dracula/winui_abi.h) uses **ABI 2** to pass overlay regions to the DLL. Rebuild the Blood app and [adapter](../sdk/winui/BUILD.md) from the same revision, then place the new DLL and [typography dictionary](typography.md#winui-3) beside the executable. An ABI 1 DLL paired with an ABI 2 app, or the reverse, fails the connection check. Daybook falls back to its Blood controls.

If the DLL, XAML or runtime is missing, or the host is unsupported or headless, `available(host)` returns false. A failed `sync` clears the whole batch. Redraw the Blood branch so the reserved space stays usable. To diagnose startup, set `DRACULA_WINUI_TRACE=1` before launching the executable. Restart after replacing either file.
