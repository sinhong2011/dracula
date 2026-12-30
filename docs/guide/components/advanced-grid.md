# Advanced data grid

> Search 1,000 files, edit a name or size and select cells across columns. Scroll sideways to see who owns each file and which version you have.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#advanced-grid) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L285)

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
| `model` | `GridModel` | Keep dracula.GridModel.new() in your app state. Call replace with columns and row-major cells. Set editable on each GridColumn that accepts edits. Use paginate(25) for 25 rows per page or paginate(0) for a single scrolling list. |
| `spec` | `GridSpec` | Set content_width above width to scroll horizontally. frozen pins the first few displayed columns when space allows. Enable reorderable for header dragging and ranges for cell selection. filter_col uses the original zero-based column index. |
| `change` | `\|move GridChange\| -> Msg` | Pass GridChange to dracula.update_grid. With ranges enabled, Ctrl+A or ⌘A selects the page. Ctrl+C or ⌘C sends .Copy(text) with tab-separated values for your app to write to the clipboard. |

## Usage

Double-click a file name or size to edit it, or press Enter or F2. Drag a header to move a column or its divider to resize it. Hold Shift while clicking or using the arrow keys to extend a selection.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
// In setup, enable editing on the File and KB columns.
// columns[0].editable = true
// columns[2].editable = true
// s.files.replace(move columns, move cells)
// s.files.paginate(25)
dracula.advanced_grid(mut v, p, "files", s.files, dracula.GridSpec {
    width, visible: 4, lang: s.lang
    content_width: std.f32.clamp(width + 156.0, 470.0, 724.0)
    frozen: 1, reorderable: true, ranges: true
    filter_col: .Some(1), filters: ["PDF", "CSV", "PNG"]
    filter_label: dracula.tr(s.lang, "All types", "所有類型", "全部类型")
}) { move event => Msg.FilesGrid(move event) }
// In update, handle Msg.FilesGrid(event).
// dracula.update_grid(mut s.files, mut cmds, move event)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
