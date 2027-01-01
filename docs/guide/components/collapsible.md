# Collapsible

> Expand or hide file details under one heading.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#collapsible) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L204)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.collapsible

```blood
pub fn collapsible<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, detail: str, open: bool, move toggle: Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `title` | `str` | Heading that stays visible. |
| `detail` | `str` | Content shown while expanded. |
| `open` | `bool` | Whether the content is visible. |
| `toggle` | `Msg` | Message sent on header activation. |

## Usage

Toggle s.details in update when you receive Msg.Details. Keep the heading visible when the details are hidden.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.collapsible(mut v, p, "file", "File details", "Notes.txt · 24 KB",
    s.details, Msg.Details)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
