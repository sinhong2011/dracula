# Duration picker

> Choose how long to reserve for a task.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#duration-picker) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L52)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.duration_picker

```blood
pub fn duration_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, minutes: [i32], selected: i32, pick: |i32| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `minutes` | `[i32]` | Positive minute values. |
| `selected` | `i32` | Selected duration in minutes. |
| `pick` | `\|i32\| -> Msg` | Map minutes to a message. |

## Usage

Store the selected minutes in update.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.duration_picker(mut v, p, "length", [15, 30, 60], s.minutes) { n => .Duration(n) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
