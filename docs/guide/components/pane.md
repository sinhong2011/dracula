# Pane

> Replay a content pane sliding up and fading in.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#pane) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `effect` | `Effect` | .Pane rises 10 points with a 300 ms spring. |
| `base` | `ui.Style` | Style to animate. Defaults to an empty ui.Style. |
| `immediate_input` | `bool` | Set true to skip the fade and allow input on the first frame. |

## Usage

For a pane with an autofocus field, set immediate_input to true. The pane still slides in while the field accepts typing.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
let style = dracula.animated(mut v, .Pane, ui.Style { bg: .Some(p.accent) })
v.rect("pane", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
