# Task list

> Advance the workflow and watch the completed count.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#task-list) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L102)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.task_list

```blood
pub fn task_list<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, tasks: [ChatTask])
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `tasks` | `[ChatTask]` | Tasks with .Pending, .Running, .Done or .Failed state. |

## Usage

Update each ChatTask as work progresses. Only .Done counts toward completion.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.task_list(mut v, p, "tasks", [
    dracula.ChatTask { label: "Read the brief", state: .Done },
    dracula.ChatTask { label: "Draft the notes", state: .Running },
    dracula.ChatTask { label: "Check the dates" }
])
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
