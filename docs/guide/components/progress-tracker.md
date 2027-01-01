# Progress tracker

> Follow account setup from the first step to completion, then reset it.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#progress-tracker) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L140)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.progress_tracker

```blood
pub fn progress_tracker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], current: u64)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | Step names in completion order. |
| `current` | `u64` | Zero-based active step. Earlier steps are complete. |

## Usage

Steps start at 0. Set s.step to the number of labels to mark every step complete.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.progress_tracker(mut v, p, "setup",
    ["Account", "Profile", "Review"], s.step)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
