# 進階資料表格

> 搜尋 1,000 個檔案，編輯檔名或大小，並跨欄選取儲存格。左右捲動可查看檔案擁有者和版本。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#advanced-grid) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L285)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
pwsh -NoProfile -File ./dracula.ps1 gallery
```

## dracula.advanced_grid

```blood
pub fn advanced_grid<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, model: GridModel, spec: GridSpec, change: |move GridChange| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `model` | `GridModel` | 將 dracula.GridModel.new() 存入應用程式狀態。呼叫 replace 傳入欄位和逐列排列的儲存格。為允許編輯的 GridColumn 設定 editable。用 paginate(25) 設定每頁 25 列，或用 paginate(0) 關閉分頁。 |
| `spec` | `GridSpec` | 將 content_width 設為大於 width 即可水平捲動。空間足夠時，frozen 會固定畫面左側指定數量的欄位。開啟 reorderable 可拖曳欄標題，開啟 ranges 可選取儲存格範圍。filter_col 使用從 0 開始的原始欄位索引。 |
| `change` | `\|move GridChange\| -> Msg` | 將 GridChange 傳給 dracula.update_grid。開啟 ranges 後，按 Ctrl+A 或 ⌘A 可選取整頁，按 Ctrl+C 或 ⌘C 會送出 .Copy(text)，由應用程式將以 Tab 分隔的資料寫入剪貼簿。 |

## 用法

連按兩下檔名或大小，或按 Enter 或 F2 開始編輯。拖曳欄標題可移動欄位，拖曳分隔線可調整欄寬。按住 Shift 再點選儲存格或按方向鍵可擴大選取範圍。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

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

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
