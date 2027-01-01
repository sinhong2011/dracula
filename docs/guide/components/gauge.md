# Gauge

> Change storage usage to move the semicircular meter.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#gauge) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L210)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.gauge

```blood
pub fn gauge<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, value: f32, total: f32)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `size` | `ui.Size` | Plot size in points, at least 12 on each axis. |
| `value` | `f32` | Current reading in the same units as total. |
| `total` | `f32` | Reading at the end of the scale. |

## Usage

Use the same unit for the reading and total. For percentages, pass 100 as the total and show the number beside the gauge.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.gauge(mut v, p, "storage", ui.Size { w: 152.0, h: 92.0 },
    s.storage.to_f32(), 100.0)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
