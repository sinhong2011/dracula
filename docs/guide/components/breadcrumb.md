# Breadcrumb

> Go back to a parent folder, then reset the path to Photos.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#breadcrumb) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L168)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.breadcrumb

```blood
pub fn breadcrumb<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], current: u64, pick: |u64| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | Path components, starting with the root. |
| `current` | `u64` | Zero-based index of the current location. |
| `pick` | `\|u64\| -> Msg` | Map a destination index to a message. |

## Usage

Keep the full path in your model. Update the current index to show just the path to the selected folder.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.breadcrumb(mut v, p, "path", ["Home", "Files", "Photos"],
    s.folder) { index => Msg.Folder(index) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
