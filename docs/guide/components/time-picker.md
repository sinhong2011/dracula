# Time picker

> Adjust the hour and minute of a daily reminder independently.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#time-picker) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L91)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.time_picker

```blood
pub fn time_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, minutes: u64, lang: Locale, pick: |u64| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `minutes` | `u64` | Minutes since midnight, wrapped to a 24-hour day. |
| `lang` | `Locale` | Locale for the four button names. |
| `pick` | `\|u64\| -> Msg` | Map the new time in minutes to a message. |

## Usage

Store minutes since midnight in s.minutes. For 9:30 AM, start at 570 and save each value from Msg.Time.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.time_picker(mut v, p, "time", s.minutes, s.lang) { minutes =>
    Msg.Time(minutes)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
