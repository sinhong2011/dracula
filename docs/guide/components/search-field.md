# Search field

> Filter files as you type. Enter chooses the first match and Escape clears the query.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#search-field) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L106)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.search_field

```blood
pub fn search_field<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField, lang: Locale,
    move submit: Msg, clear: |ui.Id| -> Msg, edit: |move ui.FieldChange| -> Msg,
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `hint` | `str` | Placeholder and accessible name. |
| `model` | `ui.TextField` | Search text, selection and IME composition. |
| `lang` | `Locale` | Locale for the clear button. |
| `submit` | `Msg` | Message for Enter after composition finishes. |
| `clear` | `\|ui.Id\| -> Msg` | Wrap the input's focus ID in a clear message. |
| `edit` | `\|move ui.FieldChange\| -> Msg` | Convert each field change into a message. |

## Usage

Apply edits with s.query.apply_change. On clear, call s.query.set("") and cmds.focus(id). Your app decides how to filter and submit results.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.search_field(mut v, p, "search", "Search files", s.query, s.lang,
    Msg.Find, { id => Msg.ClearSearch(id) }) { move edit =>
    Msg.SearchEdit(move edit)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
