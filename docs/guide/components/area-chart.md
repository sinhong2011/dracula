# Area chart

> Compare monthly user counts this year and last year.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#area-chart) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L106)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.area_chart

```blood
pub fn area_chart<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64])
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `size` | `ui.Size` | Plot size in points, at least 12 on each axis. |
| `values` | `[u64]` | Up to 64 samples in display order. The largest sets the scale. |

## Usage

Order samples by time at equal intervals. Each point here represents one month of active users.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.area_chart(mut v, p, "users", ui.Size { w: 240.0, h: 92.0 },
    [32u64, 45, 42, 68, 63, 79, 75, 94, 88, 106, 113, 124])
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
