# Message composer

> Write a reply and send it within this preview.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#composer) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/command_bar.blood#L140)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.composer

```blood
pub fn composer<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, hint: str,
    draft: ui.TextField, send: |move ComposerEvent| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `hint` | `str` | Placeholder and accessible name. |
| `draft` | `ui.TextField` | Editable text state. |
| `send` | `\|move ComposerEvent\| -> Msg` | Map ComposerEvent to a message. |

## Usage

Apply .Edit to the draft. On .Send, copy the text before clearing it.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.composer(mut v, p, "reply", "Write a reply", s.draft) { move e => .Compose(move e) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
