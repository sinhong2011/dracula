# 雙向長條圖

> 沿著同一條中軸比較傳入與傳出流量。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#bars) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L73)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.mirrored_bars

```blood
pub fn mirrored_bars<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size,
    upper: [u64], lower: [u64], colors: BarColors, count: u64, active: bool = true)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `size` | `ui.Size` | 圖表的寬度與高度，單位為點。 |
| `upper` | `[u64]` | 從中軸向上延伸的數值。 |
| `lower` | `[u64]` | 從中軸向下延伸的數值。 |
| `colors` | `BarColors` | 兩組長條、底軌與中軸的顏色。 |
| `count` | `u64` | 每組資料的預期長度。 |
| `active` | `bool` | 預設為 true。設為 false 時只顯示格線。 |

## 用法

依索引配對上下兩組資料。兩者共用峰值，數值相同的長條會等長。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.mirrored_bars(mut v, "traffic", ui.Size { w: 280.0, h: 96.0 },
    [24u64, 14, 38, 28, 26, 16, 12, 22, 28, 37, 30, 22, 17, 15, 8, 12, 14, 10,
        7, 11, 16, 28, 22, 29, 37, 32, 30, 45, 48, 37, 40, 28, 31, 21, 19, 10],
    [12u64, 16, 25, 18, 31, 15, 19, 25, 21, 30, 14, 11, 9, 17, 28, 19, 15, 12,
        18, 13, 20, 17, 11, 32, 24, 23, 17, 19, 12, 16, 29, 32, 25, 18, 12, 8],
    dracula.BarColors { upper: p.accent, lower: p.warning,
        track: p.canvas, axis: p.surface }, 36)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
