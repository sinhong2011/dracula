# Skeleton

> Switch between a loading placeholder and the finished profile.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#skeleton) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L119)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.skeleton

```blood
pub fn skeleton<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, lines: u64)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `lines` | `u64` | Number of placeholder lines beside the avatar. Zero hides the skeleton. |

## Usage

Match the placeholder height to the loaded profile so nearby controls stay in place.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.skeleton(mut v, p, "placeholder", 3u64)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
