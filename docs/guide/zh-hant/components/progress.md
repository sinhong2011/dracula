# 進度條

> 用 −10 和 +10 調整百分比，觀察進度條的長度。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#progress) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L14)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.progress

```blood
pub fn progress<Msg>(mut v: ui.View<Msg>, key: str, fill_key: str, size: ui.Size,
    track: ui.Color, ink: ui.Color, value: f32, total: f32 = 1.0, live: bool = false)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `key` | `str` | 整條軌道的識別碼。 |
| `fill_key` | `str` | 填滿區域的子識別碼，可在測試中量測寬度。 |
| `size` | `ui.Size` | 進度條的總寬與厚度，單位為點。 |
| `track` | `ui.Color` | 未填滿部分的顏色。 |
| `ink` | `ui.Color` | 已完成部分的顏色。 |
| `value` | `f32` | 完成量，單位與 total 相同。 |
| `total` | `f32` | 總量預設為 1.0。使用百分比時傳入 100.0。 |
| `live` | `bool` | 在 main 分支上，拖曳期間或數值已有動畫時傳入 true。預設為 false。 |

## 用法

直接傳入完成量與總量。進度條最長填至全寬，總量小於或等於零時顯示空白軌道。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.progress(mut v, "bar", "filled", ui.Size { w: 280.0, h: 8.0 },
    p.line, p.accent, s.level.to_f32(), 100.0)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
