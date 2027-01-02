# Approval card

> Review a line change and decide whether to allow it.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#approval-card) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L160)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.approval_card

```blood
pub fn approval_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, file: str,
    lines: [DiffLine], decide: |Approval| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `title` | `str` | Prompt to review. |
| `file` | `str` | Display path. |
| `lines` | `[DiffLine]` | Context, added and removed lines. |
| `decide` | `\|Approval\| -> Msg` | Map .Reject or .AllowOnce to a message. |

## Usage

The preview only records a decision. Validate the pending change in your app before applying it.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.approval_card(mut v, p, "edit", "Apply this edit?", "src/theme.ts", [
    dracula.DiffLine { kind: .Removed, number: 9, text: "radius = 8" },
    dracula.DiffLine { kind: .Added, number: 9, text: "radius = 12" }
]) { answer => .Decide(answer) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
