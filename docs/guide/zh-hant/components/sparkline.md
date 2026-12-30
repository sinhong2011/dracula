# 趨勢圖

> 切換時間範圍，比較 17 筆樣本的高峰。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#sparkline) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L37)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.sparkline

```blood
pub fn sparkline<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size, samples: [u64], color: ui.Color, count: u64)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `size` | `ui.Size` | 圖表的寬度與高度，單位為點。 |
| `samples` | `[u64]` | 依繪製順序排列的數值，以峰值決定比例。 |
| `color` | `ui.Color` | 折線與下方漸層使用的顏色。 |
| `count` | `u64` | 預期樣本數，請使用 2 到 65 個點。 |

## 用法

讓 count 與樣本數一致。資料不完整時只會畫出水平基線。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.sparkline(mut v, "trend", ui.Size { w: 280.0, h: 96.0 },
    [12u64, 23, 17, 29, 42, 30, 38, 32, 28, 39, 51, 38, 49, 45, 64, 58, 77],
    p.accent, 17)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
