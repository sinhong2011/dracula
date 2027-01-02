# Task row

> Check off a task or reopen it.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#task-row) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L138)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.task_row

```blood
pub fn task_row<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, done: bool, move msg: Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `title` | `str` | Task description. |
| `done` | `bool` | Current completion state. |
| `msg` | `Msg` | Message for toggling completion. |

## Usage

Use a distinct key and message for each task.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.task_row(mut v, p, "draft", "Draft the intro", s.done[0], .Task(0))
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
