# Build an advanced data grid

The [desktop file browser](../examples/gallery/file_grid.blood) and [WASM example](../web/gallery/app/file_grid.blood) use the same grid. Run `./dracula.ps1 gallery` and open **Display → Advanced data grid**. Click **Type**, then Shift-click **KB** twice. The first four sizes in the CSV group should read 937, 936, 935 and 934 KB.

[Windows capture](images/grid-sorted-windows.png) · [M1 Pro capture](images/grid-sorted-macos.png) · [API reference](reference/advanced-grid.md) · [Verification](framework-comparison.md#advanced-grid-verification)

## Set up the model

Use one `GridModel` for each independently scrollable table. Load row-major values once. In this example the first column is both fixed in the column order and a row header. The draw call pins its display slot during horizontal scrolling.

```blood
let files = dracula.GridModel.new()
files.replace([
    dracula.GridColumn { id: "row", label: "#", width: 48.0, fixed: true, row_header: true },
    dracula.GridColumn { id: "file", label: "File", min_width: 96.0, max_width: 320.0, editable: true },
    dracula.GridColumn { id: "type", label: "Type", width: 90.0 },
    dracula.GridColumn { id: "size", label: "KB", numeric: true, editable: true }
], [
    "1", "Brief.pdf", "PDF", "12",
    "2", "Costs.csv", "CSV", "49",
    "3", "Rates.csv", "CSV", "160"
])
files.paginate(25)
files.sort_by(2)
files.sort_more(3)
files.sort_more(3)
```

Keep the model in state and add `FilesGrid(dracula.GridChange)` to the application's message enum. During drawing, give the grid a stable key, the available width and a palette built with the same locale as the labels.

```blood
dracula.advanced_grid(mut v, p, "files", s.files, dracula.GridSpec {
    width, content_width: 580.0, visible: 6, frozen: 1, lang: s.lang
    ranges: true, reorderable: true, context_menu: true
}) { move event => Msg.FilesGrid(move event) }
```

Use the same message mapping in the update branch so the grid can request a follow-up when a drag reaches an edge.

```blood
.FilesGrid(event) => {
    dracula.update_grid_with(mut s.files, mut cmds, move event) { move e => Msg.FilesGrid(move e) }
}
```

The [desktop handler](../examples/gallery/main.blood) also handles `.Copy(text)` before moving the event into the model. The older `update_grid` entry still processes pointer moves. Continuous scrolling while the pointer is stationary needs `update_grid_with`. Call `files.cancel_drag()` when hiding a grid that stays in memory. Normal release, cancellation and page changes stop the gesture automatically.

## Draw custom cells

Choose **Details** in the file browser. The file column adds an icon and some files show their folder on a second line. Scroll down until **2025-12** pushes **Current files** out of the top band. Choose **Compact** to return to the plain list. Switching layouts keeps the leading row in view, subject to the new scroll limit.

![Files with two row heights and a pinned group in Traditional Chinese on Windows](images/grid-sections-windows.png)

[Same view on Mac M1 Pro](images/grid-sections-macos.png) · [Complete renderer](../examples/gallery/file_grid.blood) · [Interactive cell tests](../pkg/dracula/grid_custom_tests.blood)

Call `advanced_grid_with` for custom content. This example uses the model above and puts an action in the file column. Add `OpenFile(u64)` to the message enum and handle it in the application.

```blood
dracula.advanced_grid_with(mut v, p, "files", s.files, dracula.GridSpec {
    width, visible: 6, lang: s.lang, ranges: true, movable_rows: true
}, { move event => Msg.FilesGrid(move event) }) { mut v, cell =>
    if cell.col != 1 { return false }
    v.button_box("open", cell.text, .Fixed(cell.width), .Fixed(cell.height),
        ui.StyleId.none(), Msg.OpenFile(cell.row))
    true
}
```

Return `true` after drawing a cell. Return `false` to use the built-in text renderer. The grid handles column headings, selection and active editors. Both grid functions require `Msg: std.Storable` in generic wrappers.

- `GridCellView.row` and `col` are source indexes. `slot` is the displayed column position. `text` is the underlying value used for search, sorting and copying.
- `width` and `height` are usable logical points after horizontal padding and the row divider. Use `p.text_font` for both measurement and drawing when rendering custom text. The example uses [system fonts](system-fonts.md).
- `selected`, `active` and `checked` describe the selection, current cell and row checkbox separately.
- Set `GridSpec.tool_label` to add a toolbar action. Handle `.Tool` in the application and set `tool_selected` to reflect its state. `tool_icon` defaults to `.Scenes`. Narrow layouts keep the accessible label when only the icon fits.

## Size and group rows

Assign heights and section names by source index, before or after sorting. For the three records above, clear the sort so the example starts in file order.

```blood
let _ = files.set_sort([])
let _ = files.set_row_heights([44.0, 30.0, 30.0])
let _ = files.set_sections(["Proposals", "Finance", "Finance"])
```

Each vector needs one entry per source row. Pass `[]` to clear that setting. Invalid values leave the model unchanged. `replace` starts a fresh dataset.

- `set_row_height(points)` sets a uniform height and clears overrides. The default is 32 points. Explicit heights can range from 24 to 4,096 points. `row_height(row)` excludes the section heading.
- For wrapped text, call `measure_rows(spec)` with a callback taking the source row, source column, text and available width. Return the required row height, or zero for the default. The largest request in each row wins, with the uniform height as a minimum. Repeat after a width, content or font change. The grid cannot infer heights from arbitrary custom views.
- Consecutive matching labels form a section in display order. Each page starts a fresh run. An empty label leaves a row ungrouped. At two or more visible units the current 24-point heading stays pinned until the next section pushes it away.
- `GridSpec.visible` sets the viewport height in units of 32 points, from 1 to 256 units. `row_window(visible)` returns the page-relative block range `first..end` including partial edges, plus `height`, `offset` and `limit`. A block can contain a heading with the data still outside the viewport. The grid skips fully covered controls. It uses arithmetic for uniform rows and binary search over the current page for variable heights or groups.
- Use `scroll_limit(visible)` for the maximum offset and `reveal_row(row, visible)` to bring a source row on this page into view.

## Move rows

Enable `movable_rows` and clear any active sort. Click a grip or press Enter on it to select the row. Drag it to another row or press Alt/Option and Up or Down to move it. Holding a drag at an edge scrolls within the current page when using `update_grid_with`.

`move_row(row, target)` inserts one source row at the other's displayed position on the same unsorted page. Hidden records retain their slots. The records keep their checks, edits, heights and group labels. Moving across a group boundary can split the group.

`row_order()` returns the complete manual order, including filtered rows, even during a sort. Save it only for datasets with stable source indexes. On an unsorted grid, `set_row_order(order)` accepts a complete permutation and returns to page one. An empty order restores source order.

## Work with columns

| Gesture | Result |
| --- | --- |
| Click a sortable header or press Enter or Space | Sort by that column alone. Repeat to reverse direction. |
| Hold Shift, Ctrl or Cmd while sorting | Add an ascending key, reverse it, then remove it. Numbered arrows show priority. |
| Drag a header or press Alt/Option and Left or Right | Move the column among movable slots. Fixed slots stay in place. |
| Drag a divider or use its arrow keys | Change the width. Arrows move eight logical points. |
| Double-click a divider or press Shift+Enter on it | Fit to the heading and all matching rows across pages, subject to bounds. |
| Press Enter on a divider | Reset widths while keeping column order and the horizontal position within the new limits. |

- `width` is a starting width in logical points. Zero lets the column share remaining space. A fixed column with zero width uses its minimum. The default minimum is 38 points. Explicit bounds have a 16-point floor and a 65,536-point ceiling. A conflicting maximum yields to the minimum.
- With default flexible columns the divider trades space with its neighbor. With explicit sizes or bounds the resized column and the columns before it retain point widths. Available space goes to flexible columns that still have room to grow. Excess width adds a horizontal scrollbar.
- `fixed` locks both placement and width. `frozen` pins the first display slots when the scrolling area can retain at least 68 points. The two settings are independent.
- `sort_keys()` returns the ordered source columns and directions. `set_sort` accepts an ordered vector of `GridSort` values. It rejects the entire change for a duplicate, unknown or unsortable key. Passing an empty vector restores the manual order, initially the source order. Equal records keep their source order.
- The grid builds the visible cells and partially visible edges. Fitting a column deliberately visits every matching row. Large datasets can make a fit slower than a scroll.

## Remember the layout

Assign a stable `id` to every translated header. Without one, the displayed label becomes the ID. Save the JSON string in the application's preferences after the gesture finishes.

```blood
let saved = std.json.encode(files.column_settings())
```

After loading the next dataset with `replace`, restore the preferences. The [settings tests](../pkg/dracula/grid_settings_tests.blood) exercise translated headers and schema changes.

```blood
fn restore(mut files: dracula.GridModel, saved: str) -> u64 {
    let settings = std.json.decode<dracula.GridSettings>(saved) catch {
        std.json.Bad { .. } => return 0
    }
    files.restore_columns(settings)
}
```

The result counts matched columns. Unknown IDs, duplicate IDs and invalid widths are ignored. Fixed columns and newly added fields keep their slots. The snapshot contains order and widths. Persist sort keys, data and selections separately when needed.

## Select cells and open a menu

With `ranges` enabled, Shift-click extends from the anchor. Dragging near a viewport edge continues across virtualized rows and columns until release or the page boundary. A row header selects every column in that row. Its heading selects the page. The row checkboxes have independent state.

Use `select_columns(first, last)` to select the full page between two source columns. `selected_columns()` returns the IDs of the selected columns in display order, using the label when an ID is missing.

Set `context_menu: true` to receive `.Context(target)`. Save the target before moving the event into the updater. Build the menu from the updated selection. The host chooses the menu UI and allowed commands. The grid does not open an operating system menu itself.

- `target.col` and `target.row` refer to source indexes. A heading has `row: .None`. The point `x, y` is in window coordinates.
- In range mode, a secondary click inside the block keeps it. A click outside starts a new selection. In checkbox mode, a secondary click on an unchecked row selects only that row.
- Set `keep_selection: true` to leave the selection alone. A header request never sorts the table.

See the [context tests](../pkg/dracula/grid_context_tests.blood) for a complete message handler and the [drag tests](../pkg/dracula/grid_drag_tests.blood) for right-to-left input and cancellation.
