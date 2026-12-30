# 進階資料表格

> 表格只繪製可見的列。用方向鍵在儲存格之間移動，按 Page Up 或 Page Down 捲動一個畫面，按空白鍵選取檔案。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#advanced-grid) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L200)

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
| `model` | `GridModel` | 用 dracula.GridModel.new() 初始化。資料變更時呼叫 replace，傳入欄位和逐列排列的儲存格。用 paginate(25) 設定每頁 25 列，或用 paginate(0) 關閉分頁。 |
| `spec` | `GridSpec` | 在 GridSpec 設定表格寬度、可見列數及語言。將從 0 開始的欄位索引 filter_col 搭配 filters 使用，依該欄的值精確篩選。 |
| `change` | `\|move GridChange\| -> Msg` | 將 GridChange 轉為訊息，並將事件傳給 dracula.update_grid 以更新模型及鍵盤焦點。 |

## 用法

在 s.files 儲存 dracula.GridModel，並將 width 設為可用寬度。可搜尋與篩選全部 1,000 個檔案、跨頁選取多列，或拖曳欄位分隔線調整欄寬。檔案大小以 KB 為單位。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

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

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
