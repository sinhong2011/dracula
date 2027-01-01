# Dialog

> Open the dialog and confirm or cancel the action.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#dialog) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L90)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.floating_panel

```blood
pub fn floating_panel<Msg>(
    mut v: ui.View<Msg>, layer: str, key: str, box: ui.Box, spec: PanelSpec,
    move backdrop: Backdrop<Msg>, body: |mut ui.View<Msg>| -> (),
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `layer` | `str` | Key for the overlay and its backdrop. |
| `key` | `str` | Panel ID under the layer’s position node. |
| `box` | `ui.Box` | Panel dimensions, spacing and style. |
| `spec` | `PanelSpec` | Position, scrolling, scrim and shadow. Centers by default. |
| `backdrop` | `Backdrop<Msg>` | Use .Dialog to block clicks behind the panel. |
| `body` | `\|mut ui.View<Msg>\| -> ()` | Draw the dialog contents and actions here. |

## Usage

Place the panel in a stack. Disable background controls while it is open and return focus to the opener on close.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
let style = v.style(ui.Style { bg: .Some(p.surface), radius: 16.0 })
dracula.floating_panel(mut v, "layer", "panel",
    ui.Box { style, w: .Fixed(380.0), pad: ui.Insets.all(24.0) },
    dracula.PanelSpec {}, .Dialog) { mut v =>
    dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Close(false))
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
