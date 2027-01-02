# Mix native glass with Blood controls

Available in the source checkout after 0.6.0. The core package includes the AppKit adapter. Existing windows remain unchanged until you opt in.

Run `blood run daybook.main` on a Mac. **Glass surfaces** places AppKit material behind the sidebar, calendar, seven buttons and three schedule cards. Blood draws their content and handles focus, accessibility and clicks. **Native toolbar** independently switches the three actions at the top right to AppKit buttons. Turn both off for a fully Blood-rendered layout. The switches work with [all three themes](themes.md).

| Light | Dark |
| --- | --- |
| [![Daybook with glass panels in light mode](images/daybook-mac.png)](images/daybook-mac.png) | [![Daybook with glass panels in dark mode](images/daybook-mac-dark.png)](images/daybook-mac-dark.png) |

These M1 Pro captures show both switches enabled. The test window was inactive, so the system symbols and glass highlights can appear softer than in the foreground. Compare the toolbar controls below.

| Native toolbar on · AppKit | Native toolbar off · Blood |
| --- | --- |
| ![One glass capsule with search, language and appearance buttons](images/daybook-toolbar-mac.png) | ![Separate keyboard, language and sun buttons](images/daybook-toolbar-blood.png) |

## Choose a surface

| Surface | What to use | Result |
| --- | --- | --- |
| Whole window | `GlassBackdrop.apply(mut win)` | Blood's native backdrop behind transparent regions. Leave reading surfaces opaque. |
| Sidebar, calendar or card | `glass_panel` and `GlassLayers.sync` | A glass background sized and clipped to the Blood layout. |
| Buttons and schedule rows | `glass_button`, `glass_durations`, `glass_agenda_row` | Native material with Blood labels, messages and keyboard handling. |
| Floating navigation or actions | `bar.sync_window(mut runner, ui.app.MAIN)` | An AppKit capsule with localized `NSButton` controls that respects Blood overlays. |
| Document, sidebar rows, forms and WebUI | Existing Blood views and WebView slots | Keep the original layout, keyboard handling and design tokens. Reserve room for the bar. |

On macOS 26 and later the panels and bar use [NSGlassEffectView](https://developer.apple.com/documentation/appkit/nsglasseffectview). Earlier releases use [NSVisualEffectView](https://developer.apple.com/documentation/appkit/nsvisualeffectview). [Reduce Transparency](https://developer.apple.com/documentation/appkit/nsworkspace/accessibilitydisplayshouldreducetransparency) selects an opaque surface. Both adapters observe preference changes and report the new material on the next sync.

## Put native material behind a Blood view

Start with a model flag `layers: bool = false`. Keep the window canvas and the ancestors of a glass region transparent while the flag is set. An opaque Blood fill covers the material beneath it. This fragment uses the [Daybook model](../examples/daybook/main.blood) and the same selection messages with either renderer.

```blood
let s = a.state
let p = a.theme().palette(s.lang)
dracula.glass_panel(mut v, p, "calendar-card", if s.layers { 2 } else { 0 },
    .Calendar, ui.Box { pad: ui.Insets.all(12.0) }) { mut v =>
    dracula.calendar(mut v, p, "calendar", s.date, []) { pick => .Date(pick) }
}
dracula.glass_button(mut v, p, "light", if s.layers { 11 } else { 0 },
    "Light", a.theme() == .Light, Msg.Theme(.Light))
```

Create one `let panels = dracula.GlassLayers { wash: true }` per window inside `provide { ui.WindowHost, dracula.GlassHost }`. After each successful `dracula.next`, synchronize the committed frame. The optional wash adds a muted canvas gradient using the theme accent. Leave it off when the host already supplies a background.

```blood
let mixed = false
if a.state.prefer_layers {
    mixed = panels.sync(mut runner, ui.app.MAIN, a.theme().palette(a.state.lang)) != .Unavailable
} else if a.state.layers {
    panels.clear(runner.window_handle(ui.app.MAIN))
}
if mixed != a.state.layers {
    a.state.layers = mixed
    runner.invalidate_all()
    runner.wake_now()
}
```

- Assign each visible region a stable slot from 1 through 1,048,575 per window. Pass zero for solid Blood rendering, including on unsupported or headless hosts. Reserve consecutive slots for the choices in `glass_durations`. Duplicate live slots invalidate the group. Keep the `0xd6` high byte free in other hosted surface IDs.
- Use `.Sidebar` and `.Card` for other columns. For a custom stack, place `glass_layer(mut v, slot, kind, radius)` before the foreground. Scrolling clips the original shape. Leaving the scene removes its view. Overlay placements are skipped.
- A standalone scene can use `panels.sync_scene(win.host_handle(), scene, win.ui_scale(), p)`. The scale comes from the window's UI scale, independent of the display's pixel density.

See [Daybook's sidebar](../examples/daybook/view.blood) and [schedule](../examples/daybook/pages.blood) for nested surfaces and a mix of solid and glass controls in one window.

## Add an action bar

Start from the minimal example in this checkout. The `dracula` and `ui` dependencies need FFI permission. Use `dracula.next` for access to the runner after each frame. This example reserves a 40-point row at the top of a padded column and offers a Blood theme switch when the native bar is unavailable.

```blood
namespace minimal

@derive(Copy)
struct Model { native: bool = false, lang: dracula.Locale = .En }

@derive(Copy)
enum Msg { Theme }

fn draw(app: dracula.App<Model>, mut v: ui.View<Msg>) {
    let lang = app.state.lang
    let p = dracula.palette(app.dark, lang)
    let bg = v.style(ui.Style { bg: .Some(p.canvas) })
    v.col("workspace", ui.Box { h: .Fill, style: bg, pad: ui.Insets.all(12.0) }) { mut v =>
        v.row("toolbar", ui.Box { h: .Fixed(40.0), justify: .Center, align: .Center }) { mut v =>
            if !app.state.native {
                dracula.theme_switch(mut v, p, "theme", lang, app.dark, Msg.Theme)
            }
        }
        dracula.paragraph(mut v, p, "content",
            dracula.tr(lang, "Project notes", "專案筆記", "项目笔记"), .Heading)
    }
}

fn update(mut app: dracula.App<Model>, move msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg { .Theme => app.dark = !app.dark }
}

pub fn main() -> u8 {
    provide { ui.WindowHost, dracula.GlassHost } {
        let runner = ui.app.Runner.open<ui.app.Main, Msg>()
        defer runner.close()
        let app = dracula.App.new(Model {})
        let options = dracula.Window { title: "Notes" }
        while dracula.next(mut runner, options, mut app, { _, mut _sh => }, draw, update) {
            let host = runner.window_handle(ui.app.MAIN)
            let lang = app.state.lang
            let bar = dracula.GlassBar {
                id: 1, dark: app.dark
                title: dracula.tr(lang, "Notes", "筆記", "笔记")
                actions: [dracula.GlassAction {
                    id: 1, symbol: "circle.lefthalf.filled"
                    label: dracula.tr(lang, "Switch theme", "切換主題", "切换主题")
                }]
            }
            let mounted = bar.sync_window(mut runner, ui.app.MAIN) != .Unavailable
            let dirty = mounted != app.state.native
            app.state.native = mounted
            while bar.pop(host) is .Some(id) {
                if id == 1 { app.dark = !app.dark; dirty = true }
            }
            if dirty { runner.invalidate_all(); runner.wake_now() }
        }
        if runner.open_error_count() == 0 { 0u8 } else { 2u8 }
    }
}
```

Use the exact handle from `runner.window_handle(id)` or `win.host_handle()`. The bar never searches for the active window. IDs are nonzero. Keep each bar ID stable within its host and each action ID stable within the bar. The same IDs may be used on different windows. Call `bar.remove(host)` when a bar disappears. Closing the window releases all its native controls and queued events.

- `GlassMaterial.current()` checks platform support on the UI thread. The bar's sync methods return `.Liquid`, `.Vibrancy`, `.Opaque` or `.Unavailable`. The last case includes Windows, Linux, a headless or closed window, an invalid bar and insufficient room. Render the Blood alternative in that case.
- Set `edge` to `.Top` or `.Bottom` and `align` to `.Leading`, `.Center` or `.Trailing`. Coordinates are relative to the content view. `inset` defaults to 12 points from the chosen edge. `margin` reserves 16 horizontal points on both sides. Increase the inset when using a unified title bar.
- A bar needs a title or an action. Use up to eight actions. Labels provide the accessibility names and tooltips and replace missing SF Symbols. Set `enabled: false` to disable a button. `bar.valid()` checks the IDs, dimensions and UTF-8 byte limits of 4,096 for titles, 1,024 for labels and 256 for symbols.
- Synchronize and drain on the UI thread. `pop` returns a pressed action ID and ignores actions that are no longer present or enabled. Up to 32 pending clicks are retained per bar. Keep the bar's region clear of WebView slots.
- Native buttons use system typography. Pass the current `dark` flag to match the palette. The glass itself uses the platform's appearance and accessibility settings.

## Blood overlays and the AppKit toolbar

These M1 Pro screenshots show Blood overlays with both **Native toolbar** and **Glass surfaces** enabled.

| Menu over the sidebar | Summary over the calendar | Dialog and full-window scrim |
| --- | --- | --- |
| [![Daybook filter menu on glass](images/daybook-mac-menu.png)](images/daybook-mac-menu.png) | [![Daybook summary with native materials in dark mode](images/daybook-mac-popover.png)](images/daybook-mac-popover.png) | [![Reset dialog covering the toolbar and all four edges](images/daybook-mac-dialog.png)](images/daybook-mac-dialog.png) |

In Daybook, enable **Native toolbar** and open **All items** on the Schedule page. Click where the toolbar's language button sits. The menu closes and the language stays the same. Try the same click with **Day summary** open to dismiss the popover. With **Reset day** open, outside clicks leave the dialog in place. Press **Escape** to close it, then try the language button again.

Keep the toolbar mounted. After each committed frame, sync the glass layers first, then the bar, then read native actions. This excerpt assumes both switches are on and uses [Daybook's model and message handler](../examples/daybook/main.blood).

```blood
let host = runner.window_handle(ui.app.MAIN)
let p = a.theme().palette(a.state.lang)
let mixed = panels.sync(mut runner, ui.app.MAIN, p) != .Unavailable
let bar = native_bar(a)
let mounted = bar.sync_window(mut runner, ui.app.MAIN) != .Unavailable
let changed = a.state.layers != mixed || a.state.glass != mounted
a.state.layers = mixed
a.state.glass = mounted
if mounted && bar.pop(host) is .Some(id) && !covered(a.state) {
    let msg = match id { 1 => Msg.Page(.Search), 2 => Msg.Language, _ => Msg.Cycle }
    let _ = runner.send(mut a, ui.app.MAIN, move msg, update)
    changed = true
}
if changed { runner.invalidate_all(); runner.wake_now() }
```

For a standalone scene, call `panels.sync_scene(win.host_handle(), scene, win.ui_scale(), p)` when using glass layers, then `bar.sync_scene(win.host_handle(), scene, win.ui_scale())` and `bar.pop(win.host_handle())`. The legacy `bar.sync(host)` works for hosts without overlays. It receives no scene hit regions.

### Choose the blocking area

Blood draws the page and its overlays in separate Metal views. The AppKit toolbar stays between them. Blood handles pointer input in the overlay view. The adapter uses the [same hit rectangles](../pkg/dracula/native_overlays.blood) to guard the toolbar itself, including direct AppKit actions and keyboard focus.

A full-window overlay needs an unpadded root stack. Put margins and padding on its content children so the backdrop reaches every edge. This keeps clicks near the top and sides from reaching a button behind the backdrop. For a local popup, use a stack sized to the pane that should receive outside clicks. See [Daybook's root layout](../examples/daybook/view.blood) and [overlay definitions](../examples/daybook/overlays.blood).

| Layer | Toolbar behavior |
| --- | --- |
| `menu` or `floating_panel` with `.Dismiss(msg)` | The transparent backdrop covers the stack. A click outside the panel dismisses it without activating an underlying button. |
| `floating_panel` with `.Dialog` | The backdrop blocks the whole stack. Outside clicks leave the dialog open. |
| `.Passive` panel with a button | Only interactive hit regions intercept clicks. Uncovered toolbar points stay usable. |
| Tooltip or other paint-only overlay | Without a hit target, it leaves native input alone. |

The toolbar can remain visible through a translucent scrim. A partial overlap intercepts clicks only at covered points. When a hit rectangle covers an entire button, the adapter disables direct AppKit actions, hides the button from accessibility, drops its queued clicks and releases keyboard focus if necessary. When the whole bar is covered, the same protection applies to every action. Dismissing the overlay restores the enabled actions on the next sync.

Manage keyboard focus and app shortcuts within Blood as well. Daybook disables the covered sibling scopes, suspends **⌘K** and restores focus to the trigger after dismissal. Its `covered(a.state)` guard also discards a queued action while a window-wide overlay is open. For a local popup, keep unrelated actions available.

## Add a window backdrop

Inside the same `provide` block, apply the backdrop when the host first opens and when the appearance or accessibility settings change. A dedicated sidebar can also use `dracula.Window { title: "Notes", toolbar: .Unified { sidebar_w: 240.0 } }` with a transparent sidebar fill.

```blood
let material = dracula.GlassBackdrop { dark: app.dark, tint_rgb: 0x638ad9, tint_alpha: 0.08 }
let active = false
let _ = runner.with_window(ui.app.MAIN) { mut win => active = material.apply(mut win) }
```

If `active` is false, use a solid canvas. Set `win.set_glass(ui.GlassKnobs.off())` to restore the original backing. Headless screenshots cover only the Blood surface. Test the AppKit layer separately on a Mac.

On Windows 11, Blood supports a Desktop Acrylic backdrop. To give native Windows controls their own input, focus and accessibility inside a Blood layout, use [WinUI 3 islands](native-winui.md). Blood displays these child windows through openings in its canvas and [routes overlay input](native-winui.md#overlay-input-and-focus) while the controls stay mounted.

## Verify on macOS

```sh
blood test dracula --engine native --frozen -k glass
clang -fobjc-arc -std=c23 -Wall -Wextra -Werror -framework AppKit -framework QuartzCore tools/mac_glass_test.m -o /tmp/mac-glass-test
/tmp/mac-glass-test
clang -fobjc-arc -std=c23 -Wall -Wextra -Werror -framework AppKit -framework QuartzCore tools/mac_surfaces_test.m -o /tmp/mac-surfaces-test
/tmp/mac-surfaces-test
```

The [Blood tests](../pkg/dracula/mac_glass_tests.blood) exercise a hidden window and headless fallback. The [AppKit test](../tools/mac_glass_test.m) uses two hidden windows and checks hit testing, native button clicks, resize, reorder, fallback materials and removal.
The [layer tests](../pkg/dracula/glass_layers_tests.blood) check slot isolation and recovery. The [surface test](../tools/mac_surfaces_test.m) checks clipping, ordering, input passthrough and material changes without changing system preferences.
