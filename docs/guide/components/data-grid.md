# Data grid

> Sort the table by clicking a column header or pressing Enter on it. Use the arrow keys to move between cells.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#data-grid) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/grid.blood#L259)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.data_grid

```blood
pub fn data_grid<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, columns: [GridColumn], cells: [str],
    state: GridState, pick: |GridPick| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `columns` | `[GridColumn]` | Give each GridColumn a label. Set numeric to true for right alignment and numeric sorting, or sortable to false to disable sorting. |
| `cells` | `[str]` | Pass one flat list in row order. Missing values in the last row appear blank. |
| `state` | `GridState` | GridState tracks the active column and sort order. selected is the original zero-based row index, even after sorting. |
| `pick` | `\|GridPick\| -> Msg` | Map each GridPick to a message for sorting, selection or keyboard navigation. |

## Usage

Start with dracula.GridState {}. In update, store pick.state in s.grid and call pick.focus(mut cmds). Use dracula.table for a read-only table.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
let columns = [
    dracula.GridColumn { label: "Name" },
    dracula.GridColumn { label: "Team" },
    dracula.GridColumn { label: "Tasks", numeric: true }
]
let cells = ["Ada", "Design", "12", "Ben", "Docs", "3",
             "Dan", "Web", "24", "Chloe", "Design", "8"]
dracula.data_grid(mut v, p, "tasks", columns, cells, s.grid) { pick => Msg.Grid(pick) }
// Read-only: dracula.table(mut v, p, "tasks", columns, cells)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
