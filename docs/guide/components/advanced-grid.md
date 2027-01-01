# Advanced data grid

> Search 1,000 files, edit names and sizes, or select a range. Choose Details for custom cells and pinned groups. Drag a row by its grip before sorting.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#advanced-grid) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L353)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.advanced_grid

```blood
pub fn advanced_grid<Msg: std.Storable>(mut v: ui.View<Msg>, p: Palette, key: str, model: GridModel, spec: GridSpec, change: |move GridChange| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `model` | `GridModel` | Keep dracula.GridModel.new() in your app state. Call replace with columns and row-major cells. Use stable GridColumn IDs to save column_settings() and restore_columns(settings). Set editable on cells that accept changes, fixed to lock a column, or row_header for whole rows. Use paginate(25) for 25 rows per page or paginate(0) for a single scrolling list. |
| `spec` | `GridSpec` | Set content_width above width to scroll horizontally. frozen pins the first few displayed columns when space allows. Enable reorderable for column dragging, movable_rows for unsorted row grips, and ranges for cell selection. Use set_row_heights and set_sections on the model for grouped records. filter_col uses the original zero-based column index. |
| `change` | `\|move GridChange\| -> Msg` | For continuous edge scrolling, pass GridChange to dracula.update_grid_with and map timer messages back to this grid. With ranges enabled, Ctrl+A or ⌘A selects the page. Ctrl+C or ⌘C sends .Copy(text) with tab-separated values for your app to write to the clipboard. |

## Usage

Choose Details to group files by month. Drag the grip beside a checkbox or focus it and press Alt/Option + Up or Down. Sorting hides the grips. Click Type, then Shift-click KB to sort within each type.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
// In setup, enable editing on the File and KB columns.
// columns[0].id = "file"
// columns[0].max_width = 320.0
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
// dracula.update_grid_with(mut s.files, mut cmds, move event) { move e => Msg.FilesGrid(move e) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
