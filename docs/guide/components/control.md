# Control

> Toggle the color and corner radius of one control.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#control) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `effect` | `Effect` | .Control uses a 180 ms spring for style changes without an entrance offset. |
| `base` | `ui.Style` | Set bg and radius to the target color and corner radius. |
| `immediate_input` | `bool` | This preset already skips the entrance fade. |

## Usage

Keep the same key as the style changes. Replacing the control loses its previous shape and color.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
let ink = if s.rounded { p.success } else { p.accent }
let style = dracula.animated(mut v, .Control, ui.Style {
    bg: .Some(ink), radius: if s.rounded { 26.0 } else { 10.0 }
})
v.rect("control", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
