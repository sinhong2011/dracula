# Avatar

> Switch people to see their initials in a circular avatar.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#avatar) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L119)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.avatar

```blood
pub fn avatar<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, initials: str, name: str, size: f32)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `initials` | `str` | Short text inside the circle. |
| `name` | `str` | Full name for assistive technology. |
| `size` | `f32` | Diameter in points. |

## Usage

Provide initials separately from the full name so you can choose a suitable abbreviation for each language.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.avatar(mut v, p, "user", "AC", "Ada Chen", 44.0)
dracula.label(mut v, p, "name", "Ada Chen", .Body)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
