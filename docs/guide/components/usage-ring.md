# Usage ring

> Compare two resources as their usage changes.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#usage-ring) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L212)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.usage_ring

```blood
pub fn usage_ring<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str, ratio: f32, ink: ui.Color)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `label` | `str` | Resource name. |
| `ratio` | `f32` | Usage from 0 to 1. |
| `ink` | `ui.Color` | Ring color. |

## Usage

Use a short resource name in the center of the ring.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.usage_ring(mut v, p, "cpu", "CPU", 0.62, p.warning)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
