# Listbox

> Choose a text size with a click, the arrow keys, Home or End.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#listbox) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L31)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.listbox

```blood
pub fn listbox<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | One name per option. |
| `selected` | `u64` | Zero-based index of the active option. |
| `pick` | `\|RadioPick\| -> Msg` | Map a RadioPick to a selection message. |

## Usage

Save choice.index in s.size_index and call choice.focus(mut cmds) in update to follow keyboard navigation.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.listbox(mut v, p, "sizes", ["Small", "Medium", "Large"],
    s.size_index) { choice => Msg.Size(choice) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
