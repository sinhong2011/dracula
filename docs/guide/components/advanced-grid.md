# Advanced data grid

> Only visible rows are rendered. Use the arrow keys to move between cells, Page Up or Page Down to move by a screen and Space to select a file.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#advanced-grid) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L200)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
pwsh -NoProfile -File ./dracula.ps1 gallery
```

## dracula.advanced_grid

```blood
pub fn advanced_grid<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, model: GridModel, spec: GridSpec, change: |move GridChange| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `model` | `GridModel` | Initialize with dracula.GridModel.new(). Call replace with columns and row-major cells when the data changes. Use paginate(25) for 25 rows per page or paginate(0) for one scrolling list. |
| `spec` | `GridSpec` | Set the grid width, visible row count and language in GridSpec. Pair a zero-based filter_col with filters to offer exact matches in that column. |
| `change` | `\|move GridChange\| -> Msg` | Map GridChange to a message and pass the event to dracula.update_grid to update the model and keyboard focus. |

## Usage

Keep a dracula.GridModel in s.files. Set width to the available space. Search and filter all 1,000 files, select rows across pages and drag a column divider to resize. Sizes are in KB.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
// Once in setup, load row-major data and choose a page size.
// s.files.replace(move columns, move cells)
// s.files.paginate(25)
dracula.advanced_grid(mut v, p, "files", s.files, dracula.GridSpec {
    width, visible: 4, lang: s.lang, filter_col: .Some(1)
    filters: ["PDF", "CSV", "PNG"], filter_label: "All types"
}) { move event => Msg.FilesGrid(move event) }
// In update, forward the GridChange for Msg.FilesGrid(event).
// dracula.update_grid(mut s.files, mut cmds, move event)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
