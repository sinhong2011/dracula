# Buttons

> Try Save, Cancel and Delete to compare button styles.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#button) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L103)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.action

```blood
pub fn action<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: ActionTone, move msg: Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `text` | `str` | Label shown on the button. |
| `tone` | `ActionTone` | Choose .Primary, .Plain, .Quiet or .Danger. |
| `msg` | `Msg` | Message sent on activation. |

## Usage

Use .Primary for the main action and .Danger for destructive actions. Handle each message in update.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.action(mut v, p, "save", "Save", .Primary, Msg.Press(.Primary))
dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Press(.Plain))
dracula.action(mut v, p, "delete", "Delete", .Danger, Msg.Press(.Danger))
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
