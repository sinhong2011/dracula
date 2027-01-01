# Radio group

> Pick a delivery frequency with a click or the arrow keys.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#radio-group) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L89)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.radio_group

```blood
pub fn radio_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | Options in display order. |
| `selected` | `u64` | Zero-based index of the selected option. |
| `pick` | `\|RadioPick\| -> Msg` | Wrap the index and focus ID in an app message. |

## Usage

In update, store choice.index and call choice.focus(mut cmds) so focus follows the selected option.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.radio_group(mut v, p, "frequency", ["Daily", "Weekly", "Monthly"],
    s.frequency) { choice => Msg.Frequency(choice) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
