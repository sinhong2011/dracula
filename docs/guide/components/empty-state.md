# Empty state

> Add a sample file and remove it to return to the empty view.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#empty-state) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L93)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.empty_state

```blood
pub fn empty_state<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, detail: str)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `title` | `str` | Short heading explaining what is missing. |
| `detail` | `str` | A suggested next action. |

## Usage

Explain what to do next. Replace the empty state with content when the first file arrives.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.empty_state(mut v, p, "empty", "No files yet", "Add a file to get started.")
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
