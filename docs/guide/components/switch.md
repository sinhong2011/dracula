# Switch

> Turn automatic saving on or off.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#switch) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L39)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.toggle

```blood
pub fn toggle<Msg>(
    mut v: ui.View<Msg>, key: str, label: str, checked: bool, move action: Msg,
    spec: ToggleSpec,
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `key` | `str` | Stable ID within the parent. |
| `label` | `str` | Accessible name for the switch. |
| `checked` | `bool` | Current on or off state. |
| `action` | `Msg` | Message to toggle the value in your model. |
| `spec` | `ToggleSpec` | Track colors, thumb, size, hit height and disabled state. |

## Usage

Draw the visible label beside the switch. Pass the same text to label for screen readers.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.toggle(mut v, "auto", "Save automatically", s.auto_save, Msg.Toggle,
    dracula.ToggleSpec { on: p.accent, off: p.line,
        thumb: if s.auto_save { p.on_accent } else { p.surface } })
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
