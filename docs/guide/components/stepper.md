# Stepper

> Adjust the quantity from 1 to 9. Each end disables its own button.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#stepper) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L22)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.stepper

```blood
pub fn stepper<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, value: i32, min: i32, max: i32,
    lang: Locale, change: |i32| -> Msg,
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `value` | `i32` | Current integer value. |
| `min` | `i32` | Lowest allowed value, inclusive. |
| `max` | `i32` | Highest allowed value, inclusive. |
| `lang` | `Locale` | Locale for the decrease and increase buttons. |
| `change` | `\|i32\| -> Msg` | Map the next value to a message. |

## Usage

Store the number from change directly in your model. The stepper calculates the next value for you.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.stepper(mut v, p, "quantity", s.quantity, 1, 9, s.lang) { value =>
    Msg.Quantity(value)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
