# Progress ring

> Press +10 to extend the arc clockwise or −10 to shorten it.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#ring) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L4)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.progress_ring

```blood
pub fn progress_ring<Msg>(
    mut v: ui.View<Msg>, key: str, size: ui.Size, track: ui.Color, ink: ui.Color,
    value: f32, total: f32 = 1.0, width: f32 = 3.0, live: bool = false,
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `key` | `str` | Stable ID within the parent. |
| `size` | `ui.Size` | Canvas dimensions in points. |
| `track` | `ui.Color` | Color of the empty track. |
| `ink` | `ui.Color` | Color of the completed portion. |
| `value` | `f32` | Completed amount in the same units as total. |
| `total` | `f32` | Full amount. Defaults to 1.0. Use 100.0 for percentages. |
| `width` | `f32` | Stroke width in points. Defaults to 3.0. |
| `live` | `bool` | On main, pass true during direct dragging or when the value already animates. Defaults to false. |

## Usage

Use a square canvas for an even margin. The ring fits the shorter side and starts at the top.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.progress_ring(mut v, "ring", ui.Size { w: 80.0, h: 80.0 },
    p.line, p.accent, s.level.to_f32(), 100.0, 6.0)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
