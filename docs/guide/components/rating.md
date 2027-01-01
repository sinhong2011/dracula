# Rating

> Choose a star rating with the pointer or arrow keys.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#rating) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L74)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.rating

```blood
pub fn rating<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, value: u64, lang: Locale, pick: |RadioPick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `value` | `u64` | Number of filled stars, from 0 to 5. |
| `lang` | `Locale` | Locale for accessible star labels. |
| `pick` | `\|RadioPick\| -> Msg` | The index is the score from 1 to 5. The ID identifies the star to focus. |

## Usage

Use 0 for an unrated item. In update, store choice.index as the score and call choice.focus(mut cmds) to move focus.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.rating(mut v, p, "stars", s.stars, s.lang) { choice =>
    Msg.Stars(choice)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
