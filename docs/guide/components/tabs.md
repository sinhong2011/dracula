# Tabs

> Switch mailboxes with a click or the arrow keys.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#tabs) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L229)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tabs

```blood
pub fn tabs<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | One label per panel. |
| `selected` | `u64` | Zero-based index of the active tab. |
| `pick` | `\|RadioPick\| -> Msg` | Wrap the new index and focus ID in a message. |

## Usage

Store choice.index and call choice.focus(mut cmds) in update. Draw the corresponding panel below the tabs and keep its state in your model.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
v.col("messages", ui.Box { gap: 12.0 }) { mut v =>
    dracula.tabs(mut v, p, "mail", ["Inbox", "Sent", "Drafts"],
        s.mailbox) { choice => Msg.Mailbox(choice) }
    let panels = ["3 new messages", "12 sent", "2 drafts"]
    dracula.label(mut v, p, "summary", panels[s.mailbox], .Body)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
