# Accordion

> Open a question to read its answer. Select it again to collapse it.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#accordion) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L195)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.accordion

```blood
pub fn accordion<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, titles: [str], details: [str],
    open: Option<u64>, pick: |Option<u64>| -> Msg,
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `titles` | `[str]` | Section headings in display order. |
| `details` | `[str]` | Body text paired with each heading. |
| `open` | `Option<u64>` | Use .Some(index) for a zero-based index or .None to collapse all. |
| `pick` | `\|Option<u64>\| -> Msg` | Map the next open state to a message. |

## Usage

Store the option returned by pick. A single optional index lets you open one section at a time or close them all.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.accordion(mut v, p, "help", ["Offline use", "Updates"],
    ["Open saved files offline.", "Check for updates on launch."],
    s.expanded) { next => Msg.Expand(next) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
