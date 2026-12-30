# Popup

> Replay a popup settling into place from above.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#popup) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `effect` | `Effect` | .Popup drops 6 points with a 210 ms spring. |
| `base` | `ui.Style` | Style to animate. Defaults to an empty ui.Style. |
| `immediate_input` | `bool` | Set true to skip the fade and allow input on the first frame. |

## Usage

Mount the popup when it opens. Removing it closes it immediately because this effect has no exit fade.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
let style = dracula.animated(mut v, .Popup, ui.Style { bg: .Some(p.accent) })
v.rect("popup", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
