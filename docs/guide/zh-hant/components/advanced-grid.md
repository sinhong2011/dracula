# 進階資料表格

> 搜尋 1,000 個檔案、編輯檔名或大小，或跨欄選取儲存格。切換到「詳細資料」可查看自訂儲存格和置頂分組標題，未排序時可用把手拖曳整列。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#advanced-grid) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L353)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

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

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `model` | `GridModel` | 將 dracula.GridModel.new() 存入應用程式狀態。呼叫 replace 傳入欄位和逐列排列的儲存格。為 GridColumn 指定固定 ID，使用 column_settings() 儲存版面，並以 restore_columns(settings) 還原。editable 開放編輯，fixed 鎖定位置與寬度，row_header 選取整列。用 paginate(25) 設定每頁 25 列，或用 paginate(0) 關閉分頁。 |
| `spec` | `GridSpec` | 將 content_width 設為大於 width 即可水平捲動。空間足夠時，frozen 會固定畫面左側指定數量的欄位。開啟 reorderable 可拖曳欄標題，movable_rows 可在未排序時換列，ranges 可選取儲存格範圍。用 set_row_heights 和 set_sections 設定列高與分組。filter_col 使用從 0 開始的原始欄位索引。 |
| `change` | `\|move GridChange\| -> Msg` | 將 GridChange 傳給 dracula.update_grid_with，並將計時器事件傳回同一表格，即可在拖曳至邊緣時連續捲動。開啟 ranges 後，按 Ctrl+A 或 ⌘A 可選取整頁，按 Ctrl+C 或 ⌘C 會送出 .Copy(text)，由應用程式將以 Tab 分隔的資料寫入剪貼簿。 |

## 用法

點選「詳細資料」按月份分組。拖曳核取方塊旁的把手，或聚焦後按 Alt／Option 加上下鍵移動檔案。排序時把手會隱藏。點選「類型」，再按住 Shift 點選 KB，可在各類型內依大小排序。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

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

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
