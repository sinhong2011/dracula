# Dracula · Question card · 提問卡 · 提问卡 · v0.7.0 and `main`

Pick one answer with the mouse or arrow keys.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#question-card) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L209)

Run `dracula run --example daybook` with the [CLI](https://sinhong2011.github.io/dracula/#install) or [add the Git dependency](https://github.com/sinhong2011/dracula/blob/main/docs/package.md).

## dracula.question_card

```blood
pub fn question_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, question: str, answers: [str],
    selected: Option<u64>, pick: |RadioPick| -> Msg)
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme palette from a.theme().palette(lang).
- `key` (`str`) Stable ID within the parent.
- `question` (`str`) Question above the answers.
- `answers` (`[str]`) Options in display order.
- `selected` (`Option<u64>`) Zero-based index or .None.
- `pick` (`|RadioPick| -> Msg`) Map RadioPick to a message.

## Usage

Store .Some(pick.index) and call pick.focus(mut cmds) in update.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.question_card(mut v, p, "where", "Where should I save it?",
    ["This device", "Shared folder"], s.choice) { pick => .Choose(pick) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
