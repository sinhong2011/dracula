# 熱圖

> 查看兩個專案在 48 天內的提交活動。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#heatmap) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L188)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.heatmap

```blood
pub fn heatmap<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64], columns: u64)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `size` | `ui.Size` | 繪圖尺寸，寬高至少各 12 點。 |
| `values` | `[u64]` | 按顯示順序傳入最多 64 筆資料，以最大值決定比例。 |
| `columns` | `u64` | 每列的格數，設為 0 時不繪製。 |

## 用法

逐列傳入數值。每列 12 個欄位，48 筆資料剛好填滿四列。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.heatmap(mut v, p, "activity", ui.Size { w: 240.0, h: 92.0 },
    [0u64, 1, 3, 0, 2, 4, 1, 0, 4, 5, 3, 2,
     1, 2, 0, 1, 5, 3, 2, 4, 2, 5, 4, 3,
     3, 1, 0, 2, 3, 4, 0, 1, 3, 4, 1, 2,
     1, 0, 3, 4, 1, 2, 3, 0, 1, 3, 5, 4], 12u64)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
