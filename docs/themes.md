# Themes and desktop controls

These APIs are in the source tree after v0.6.0. From the repository root, run `blood run daybook.main`. Use the sidebar to switch appearance. The calendar, chat and review panes retain their state. The example uses local data and sends no messages to a service.

- On macOS, toggle [Glass surfaces](native-glass.md) for the sidebar, calendar, buttons and schedule cards. Toggle **Native toolbar** separately to compare the same three actions in AppKit and Blood.
- On Windows 11 x64, [build the WinUI 3 adapter](native-winui.md) and switch **WinUI 3** on or off. Daybook passes the current palette and locale to the native navigation, calendar, buttons and agenda rows each frame.

![Daybook on Apple silicon with a native glass toolbar above a Blood calendar and schedule](images/daybook-mac.png)

See [Typography](typography.md) for the five text styles, emphasis levels, WebUI variables and optional WinUI 3 resources.

## Use the framework logo

Place `dracula.logo(mut v, "logo", 32.0)` beside a visible product name. The logo is decorative and scales in logical points. Its default size is 36. The bat keeps its official colors in every theme. Daybook and the desktop gallery use this same Blood component.

## Pick a palette

```blood
let app = dracula.App.new(Model {})
app.use_theme(.Light)
let p = app.theme().palette(.ZhHant)
let t = p.tokens()
```

Set the theme when creating the model or in an update handler. In the draw function, derive `p` from the current theme and locale on every frame. To use a palette without an app, call `dracula.Theme.Dark.palette(.En)`.

| Theme | Preference key | Canvas / surface | Primary action | Accent |
| --- | --- | --- | --- | --- |
| `.Light` | `light` | #F5F5F6 / #FFFFFF | #19191C | #6344BF |
| `.Dark` | `dark` | #19191C / #232327 | #F4F4F6 | #C4ABFF |
| `.Darcula` | `darcula` | #17171D / #23232D | #C5AEFF | #C5AEFF |
| `.DarculaLight` | `darcula-light` | #F7F7FB / #FFFFFF | #6540B8 | #6540B8 |

New apps still start in **Darcula**. Existing calls to `dracula.palette(dark, lang)` retain the two violet palettes. A switch that flips `app.dark` stays within the chosen pair. Store `app.theme().key()` in preferences and restore it with `dracula.Theme.parse(key)`, which returns `.None` for unknown keys.

The neutral pair draws on [Ashlar UI's tokens](https://github.com/ashlarjs/ashlar-ui/blob/main/packages/tokens/styles/globals.css). Primary buttons use the foreground color. Dracula violet marks focus, selected dates and progress. Give a panel its own palette with `dracula.Palette { accent: brand, ..p }` and call `.tokens()` on the result to derive its tint. Set a matching `on_accent` when changing contrast.

| Use | Token |
| --- | --- |
| Panels and controls | `t.sidebar`, `t.raised`, `t.sunken`, `t.primary`, `t.on_primary` |
| Interaction | `t.hover`, `t.selection`, `t.tint` |
| Translucent fill | `t.glass`. For a native material, see [Mix native glass with Blood controls](native-glass.md). |
| Corner radii in points | `t.control_radius`, `t.card_radius`, `t.shell_radius` use 10, 16, 22 in neutral themes and 8, 12, 16 in violet themes |
| Spacing in points | `t.related` 8, `t.group` 16, `t.section` 32 |

## Match a WebUI region

With the optional `dracula.web` dependency, pass the same theme when constructing a reply.

```blood
let reply = dracula.web.Html.parse("<p>Monday</p>", app.dark, p.lang, .Some(app.theme()))
```

The fourth argument sets `data-dracula-theme` and determines the document's light or dark mode. Omit it for the previous WebUI defaults. The same argument is available on `AppPage.trusted` for app-owned content. Keep generated fragments on the restricted `Html.parse` path. A theme change leaves the content policy intact.

Use `--background`, `--card`, `--sidebar`, `--surface-raised` and `--surface-sunken` for layers. Controls can share `--primary`, `--primary-foreground`, `--action`, `--on-action`, `--fill-hover`, `--selection`, `--tint` and `--radius-control`. The native palette's accent maps to `--action`. Ashlar's `--accent` remains a surface color.

## Search and compose

Press **⌘K** or **Ctrl+K** in Daybook. The model owns `commands: dracula.CommandBar` and `draft: ui.TextField`. These are excerpts from [the views](../examples/daybook/pages.blood) and [the event handlers](../examples/daybook/main.blood).

```blood
dracula.command_bar(mut v, p, "commands", "Search", s.commands, [
    dracula.CommandItem { id: 1, title: "Schedule", icon: .Clock }
    dracula.CommandItem { id: 2, title: "Conversation", icon: .Wave, detail: "Launch brief" }
]) { move event => .Command(move event) }

dracula.composer(mut v, p, "message", "Write a message", s.draft) {
    move event => .Compose(move event)
}
```

Use unique command IDs. The bar ranks title prefixes first, then other title and detail matches. The arrow keys wrap, Enter selects, and Escape dismisses. Page buttons appear above six results. Handle `.Run(id)` and `.Dismiss` yourself and pass the remaining events to `s.commands.apply(move event)`. Handle composer edits with `s.draft.apply_change(change)`. Clear the draft after accepting `.Send`. A pending IME composition suppresses submission.

## More examples

These Windows previews use the portable actions. See [planner controls](planner.md) and [conversation controls](conversation.md) for keyboard behavior, data types, and event handling.

| Light · Schedule | Dark · Conversation |
| --- | --- |
| ![Light planner](images/daybook-light.png) | ![Dark chat in Traditional Chinese](images/daybook-dark.png) |
| **Darcula · Review** | **Light · Search** |
| ![Review and approval controls](images/daybook-darcula.png) | ![Command bar in Simplified Chinese](images/daybook-search.png) |
