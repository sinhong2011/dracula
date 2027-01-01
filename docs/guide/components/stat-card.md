# Stat card

> Compare active users and weekly changes across two weeks.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#stat-card) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L78)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.stat_card

```blood
pub fn stat_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, spec: StatSpec)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `spec` | `StatSpec` | StatSpec requires title and value. Set change to show a badge and tone for its color. The default tone is .Info. |

## Usage

Format the value and change before passing them in. Choose a tone that reflects what the change means.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.stat_card(mut v, p, "users", dracula.StatSpec {
    title: "Active users", value: "1,284", change: "+30.2%", tone: .Success
})
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
