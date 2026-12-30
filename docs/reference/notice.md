# Dracula · Inline notices · 行內提示 · 行内提示 · v0.5.0 and `main`

Compare information, success and error messages in place.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#notice) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L193)

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/#install) or [add the Git dependency](https://github.com/sinhong2011/dracula/blob/main/docs/package.md).

## dracula.notice

```blood
pub fn notice<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone)
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme colors from dracula.palette(app.dark).
- `key` (`str`) Stable ID within the parent.
- `text` (`str`) Message that wraps to the available width.
- `tone` (`NoticeTone`) Choose .Info, .Success, .Warning or .Error.

## Usage

Give each notice its own key. The symbol and color follow the tone, and screen readers announce the message politely.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.notice(mut v, p, "info", "Updates are available", .Info)
dracula.notice(mut v, p, "ok", "All files are up to date", .Success)
dracula.notice(mut v, p, "error", "Could not connect to the server", .Error)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
