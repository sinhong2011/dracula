# Dracula · Navigation · 導覽 · 导航 · v0.5.0 and `main`

Replay the short entrance for a navigation item.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#navigation) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L10)

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/#install) or [add the Git dependency](https://github.com/sinhong2011/dracula/blob/main/docs/package.md).

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `effect` (`Effect`) .Navigation starts 3 points below the final position and takes 160 ms.
- `base` (`ui.Style`) Style to animate. Defaults to an empty ui.Style.
- `immediate_input` (`bool`) Set true to skip the fade and allow input on the first frame.

## Usage

Keep the parent mounted. Change the child key when the destination changes to replay the entrance.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
let style = dracula.animated(mut v, .Navigation, ui.Style { bg: .Some(p.accent) })
v.rect("navigation", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
