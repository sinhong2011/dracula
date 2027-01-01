# 資料表格

> 點選欄位標題或在標題上按 Enter 排序，使用方向鍵在儲存格間移動。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#data-grid) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/grid.blood#L259)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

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

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `columns` | `[GridColumn]` | 為每個 GridColumn 設定 label。將 numeric 設為 true 可靠右對齊並按數值排序，將 sortable 設為 false 可停用排序。 |
| `cells` | `[str]` | 依列將資料放入同一份清單，最後一列缺少的儲存格會留白。 |
| `state` | `GridState` | GridState 記錄目前欄位與排序方式。排序後 selected 仍為原始資料的列索引，從 0 開始。 |
| `pick` | `\|GridPick\| -> Msg` | 將 GridPick 轉為訊息，處理排序、選取與鍵盤導覽。 |

## 用法

以 dracula.GridState {} 初始化。在 update 將 pick.state 存入 s.grid，再呼叫 pick.focus(mut cmds)。唯讀表格可用 dracula.table。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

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

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
