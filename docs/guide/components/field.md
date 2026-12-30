# Text field

> Type a message and press Enter to submit it.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#field) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L158)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.field

```blood
pub fn field<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField,
    move submit: Msg, edit: |move ui.FieldChange| -> Msg,
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | ID of the input itself. Use it to request focus. |
| `hint` | `str` | Placeholder shown when the field is empty. |
| `model` | `ui.TextField` | Text, selection and IME composition state. |
| `submit` | `Msg` | Message for Enter after composition finishes. |
| `edit` | `\|move ui.FieldChange\| -> Msg` | Wraps each edit in an app message. |

## Usage

Apply edits with s.draft.apply_change. If you add a submit button, check that marked_line is empty before sending.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.field(mut v, p, "text", "Type a message", s.draft, Msg.Submit) { move change =>
    Msg.Edit(move change)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
