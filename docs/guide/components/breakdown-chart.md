# Breakdown chart

> Compare time spent on focus work, meetings and admin.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#breakdown-chart) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L179)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.breakdown_chart

```blood
pub fn breakdown_chart<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64])
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `size` | `ui.Size` | Plot size in points, at least 12 on each axis. |
| `values` | `[u64]` | Up to 64 weights. Colors cycle through accent, success, warning and danger in order. |

## Usage

Keep category order stable when changing dates so each segment retains its color. Show the exact shares in a legend.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.breakdown_chart(mut v, p, "time", ui.Size { w: 220.0, h: 24.0 },
    [60u64, 25, 15])
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
