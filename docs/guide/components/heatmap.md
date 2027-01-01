# Heatmap

> Explore commit activity across two projects over 48 days.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#heatmap) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L188)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.heatmap

```blood
pub fn heatmap<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64], columns: u64)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `size` | `ui.Size` | Plot size in points, at least 12 on each axis. |
| `values` | `[u64]` | Up to 64 samples in display order. The largest sets the scale. |
| `columns` | `u64` | Cells per row. Zero leaves the plot blank. |

## Usage

Supply values one row at a time. With 12 columns, 48 samples fill four rows.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.heatmap(mut v, p, "activity", ui.Size { w: 240.0, h: 92.0 },
    [0u64, 1, 3, 0, 2, 4, 1, 0, 4, 5, 3, 2,
     1, 2, 0, 1, 5, 3, 2, 4, 2, 5, 4, 3,
     3, 1, 0, 2, 3, 4, 0, 1, 3, 4, 1, 2,
     1, 0, 3, 4, 1, 2, 3, 0, 1, 3, 5, 4], 12u64)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
