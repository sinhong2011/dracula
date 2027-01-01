# Pagination

> Jump to a page or move one page at a time with the arrows.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#pagination) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L197)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.pagination

```blood
pub fn pagination<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, page: u64, total: u64, lang: Locale, pick: |u64| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `page` | `u64` | Current page, starting at 1. |
| `total` | `u64` | Number of pages. |
| `lang` | `Locale` | Locale for the page controls. |
| `pick` | `\|u64\| -> Msg` | Map the requested page number to a message. |

## Usage

Page numbers start at 1. Store the chosen page in update and use it to load the matching records.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.pagination(mut v, p, "pages", s.page, 5u64, s.lang) { number =>
    Msg.Page(number)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
