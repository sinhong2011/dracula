# Dracula · Chat bubble · 對話氣泡 · 对话气泡 · `main only`

Compare a sent message with the reply.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#chat-bubble) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L9)

Use the [source package](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.en.md) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.chat_bubble

```blood
pub fn chat_bubble<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, side: ChatSide, width: f32)
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme palette from a.theme().palette(lang).
- `key` (`str`) Stable ID within the parent.
- `text` (`str`) Message text.
- `side` (`ChatSide`) Use .User or .Assistant.
- `width` (`f32`) Available column width in points.

## Usage

Use one stable key per message, including while text streams in.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.chat_bubble(mut v, p, "ask", "When are we free?", .User, width)
dracula.chat_bubble(mut v, p, "reply", "Thursday after lunch.", .Assistant, width)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
