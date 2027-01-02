# Agenda row

> Review an appointment and mark it complete.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#agenda-row) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L160)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.agenda_row

```blood
pub fn agenda_row<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, item: AgendaItem, move msg: Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `item` | `AgendaItem` | Time, title, detail and completion. |
| `msg` | `Msg` | Message for toggling completion. |

## Usage

Format time and detail for the user’s locale.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.agenda_row(mut v, p, "review", dracula.AgendaItem {
    time: "13:00", title: "Design review", detail: "30 min", done: s.done[1]
}, .Task(1))
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
