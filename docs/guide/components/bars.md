# Mirrored bars

> Compare incoming and outgoing traffic on one axis.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#bars) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L73)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.mirrored_bars

```blood
pub fn mirrored_bars<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size,
    upper: [u64], lower: [u64], colors: BarColors, count: u64, active: bool = true)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `key` | `str` | Stable ID within the parent. |
| `size` | `ui.Size` | Chart width and height in points. |
| `upper` | `[u64]` | Values that extend above the axis. |
| `lower` | `[u64]` | Values that extend below the axis. |
| `colors` | `BarColors` | Colors for both series, the tracks and the axis. |
| `count` | `u64` | Expected length of each series. |
| `active` | `bool` | Defaults to true. Set false to show only the grid. |

## Usage

Pair the samples by index. Both series use the same peak, so equal values produce equal bar lengths.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.mirrored_bars(mut v, "traffic", ui.Size { w: 280.0, h: 96.0 },
    [24u64, 14, 38, 28, 26, 16, 12, 22, 28, 37, 30, 22, 17, 15, 8, 12, 14, 10,
        7, 11, 16, 28, 22, 29, 37, 32, 30, 45, 48, 37, 40, 28, 31, 21, 19, 10],
    [12u64, 16, 25, 18, 31, 15, 19, 25, 21, 30, 14, 11, 9, 17, 28, 19, 15, 12,
        18, 13, 20, 17, 11, 32, 24, 23, 17, 19, 12, 16, 29, 32, 25, 18, 12, 8],
    dracula.BarColors { upper: p.accent, lower: p.warning,
        track: p.canvas, axis: p.surface }, 36)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
