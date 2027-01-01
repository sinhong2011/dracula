# Button group

> Zoom out, reset the scale or zoom in with three connected buttons.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#button-group) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L5)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.button_group

```blood
pub fn button_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], press: |u64| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | Command names in display order. |
| `press` | `\|u64\| -> Msg` | Map the zero-based command index to a message. |

## Usage

Map each index to a command. Here the outer buttons change zoom by 10 points and Reset returns to 100%.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.button_group(mut v, p, "zoom", ["Zoom out", "Reset", "Zoom in"]) {
    index => Msg.Zoom(index)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
