# Badge

> Move a draft through review to publication and watch its status change.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#badge) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L102)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.badge

```blood
pub fn badge<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `text` | `str` | Status label. |
| `tone` | `NoticeTone` | Choose .Info, .Success, .Warning or .Error. |

## Usage

Pair a short status label with a tone. Keep the label meaningful even when the color is hard to distinguish.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.badge(mut v, p, "draft", "Draft", .Info)
dracula.badge(mut v, p, "review", "In review", .Warning)
dracula.badge(mut v, p, "published", "Published", .Success)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
