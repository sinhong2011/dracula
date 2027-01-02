# Calendar

> Browse months and compare the workload by day.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#calendar) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner.blood#L190)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.calendar

```blood
pub fn calendar<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, selected: PlanDate, levels: [f32], pick: |DatePick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `selected` | `PlanDate` | Date to select and display. |
| `levels` | `[f32]` | Load from 0 to 1 starting at day one. |
| `pick` | `\|DatePick\| -> Msg` | Store pick.date and call pick.focus(mut cmds) in update. |

## Usage

Use dracula.calendar_compact with the same arguments in a short pane.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.calendar(mut v, p, "month", s.date, [0.2, 0.8, 0.4]) { pick => .Date(pick) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
