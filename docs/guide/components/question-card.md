# Question card

> Pick one answer with the mouse or arrow keys.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#question-card) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L209)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.question_card

```blood
pub fn question_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, question: str, answers: [str],
    selected: Option<u64>, pick: |RadioPick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `question` | `str` | Question above the answers. |
| `answers` | `[str]` | Options in display order. |
| `selected` | `Option<u64>` | Zero-based index or .None. |
| `pick` | `\|RadioPick\| -> Msg` | Map RadioPick to a message. |

## Usage

Store .Some(pick.index) and call pick.focus(mut cmds) in update.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.question_card(mut v, p, "where", "Where should I save it?",
    ["This device", "Shared folder"], s.choice) { pick => .Choose(pick) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
