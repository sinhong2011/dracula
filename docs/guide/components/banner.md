# Banner

> Dismiss an update announcement and show it again.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#banner) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L164)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.banner

```blood
pub fn banner<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone, lang: Locale, move close: Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `text` | `str` | Announcement text. |
| `tone` | `NoticeTone` | NoticeTone for the icon and colors. |
| `lang` | `Locale` | Locale for the dismiss button. |
| `close` | `Msg` | Message sent when the banner is dismissed. |

## Usage

Keep visibility in s.banner. Set it to false on dismissal and restore it when a new update arrives.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
if s.banner {
    dracula.banner(mut v, p, "updates", "Updates available", .Info, s.lang, Msg.Banner)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
