# Sparkline

> Switch time ranges to compare peaks across 17 samples.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#sparkline) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L37)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.sparkline

```blood
pub fn sparkline<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size, samples: [u64], color: ui.Color, count: u64)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `key` | `str` | Stable ID within the parent. |
| `size` | `ui.Size` | Width and height of the chart in points. |
| `samples` | `[u64]` | Values in drawing order, scaled to the peak. |
| `color` | `ui.Color` | Line color and tint for the area below it. |
| `count` | `u64` | Expected sample count. Use 2 to 65 points. |

## Usage

Keep count equal to the sample length. An incomplete series draws a flat baseline.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.sparkline(mut v, "trend", ui.Size { w: 280.0, h: 96.0 },
    [12u64, 23, 17, 29, 42, 30, 38, 32, 28, 39, 51, 38, 49, 45, 64, 58, 77],
    p.accent, 17)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
