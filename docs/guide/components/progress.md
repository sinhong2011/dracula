# Progress bar

> Adjust the percentage with −10 and +10 to see the bar fill.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#progress) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L14)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.progress

```blood
pub fn progress<Msg>(mut v: ui.View<Msg>, key: str, fill_key: str, size: ui.Size,
    track: ui.Color, ink: ui.Color, value: f32, total: f32 = 1.0, live: bool = false)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `key` | `str` | ID of the full track. |
| `fill_key` | `str` | Child ID for measuring the fill in tests. |
| `size` | `ui.Size` | Full width and thickness of the bar in points. |
| `track` | `ui.Color` | Color of the empty track. |
| `ink` | `ui.Color` | Color of the completed portion. |
| `value` | `f32` | Completed amount in the same units as total. |
| `total` | `f32` | Full amount. Defaults to 1.0. Use 100.0 for percentages. |
| `live` | `bool` | On main, pass true during direct dragging or when the value already animates. Defaults to false. |

## Usage

Pass completed and total counts directly. The bar stops at full width and stays empty for a nonpositive total.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.progress(mut v, "bar", "filled", ui.Size { w: 280.0, h: 8.0 },
    p.line, p.accent, s.level.to_f32(), 100.0)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
