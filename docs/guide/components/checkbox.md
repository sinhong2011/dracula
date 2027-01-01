# Checkbox

> Choose email updates, push notifications or both.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#checkbox) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L51)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.checkbox

```blood
pub fn checkbox<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str, checked: bool, move msg: Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `label` | `str` | Visible and accessible label. |
| `checked` | `bool` | True draws the check mark. |
| `msg` | `Msg` | Message sent when the choice is toggled. |

## Usage

Keep a Boolean for each independent choice. Toggle it in update when the box or its label is activated.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
v.col("alerts", ui.Box { gap: 4.0 }) { mut v =>
    dracula.checkbox(mut v, p, "email", "Email updates", s.email, Msg.Email)
    dracula.checkbox(mut v, p, "push", "Push notifications", s.push, Msg.Push)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
