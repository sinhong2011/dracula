# Swatch picker

> Pick a color with a click or the arrow keys and read its hex value.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#swatch-picker) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L7)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.swatch_picker

```blood
pub fn swatch_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, colors: [ui.Color], labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `colors` | `[ui.Color]` | Swatch colors in display order. |
| `labels` | `[str]` | An accessible name for each color. |
| `selected` | `u64` | Zero-based index of the chosen color. |
| `pick` | `\|RadioPick\| -> Msg` | Map the selection to a message carrying RadioPick. |

## Usage

Pair each color with a label. Store choice.index in s.swatch and call choice.focus(mut cmds) in update.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.swatch_picker(mut v, p, "colors",
    [p.accent, p.success, p.warning, p.danger, p.ink],
    ["Accent", "Success", "Warning", "Danger", "Text"],
    s.swatch) { choice => Msg.Swatch(choice) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
