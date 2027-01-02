# Week strip

> Choose a day and compare seven progress rings.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#week-strip) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner.blood#L138)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.week_strip

```blood
pub fn week_strip<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, selected: PlanDate, progress: [f32], pick: |DatePick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `selected` | `PlanDate` | Date to select and display. |
| `progress` | `[f32]` | Monday to Sunday, each from 0 to 1. |
| `pick` | `\|DatePick\| -> Msg` | Store pick.date and call pick.focus(mut cmds) in update. |

## Usage

Supply new progress values when the selected week changes.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.week_strip(mut v, p, "week", s.date,
    [0.9, 1.0, 0.35, 0.5, 0.2, 0.0, 0.0]) { pick => .Date(pick) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
