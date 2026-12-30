# 導覽

> 重播導覽項目的短距離進場動畫。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#navigation) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `effect` | `Effect` | .Navigation 使用 250 毫秒的彈簧動畫向上移動 4 點。 |
| `base` | `ui.Style` | 要套用動效的樣式，預設為空的 ui.Style。 |
| `immediate_input` | `bool` | 設為 true 可略過淡入，第一格就能接受輸入。 |

## 用法

保留父層，切換目的地時再變更子項目的識別碼，讓進場動畫重新播放。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
let style = dracula.animated(mut v, .Navigation, ui.Style { bg: .Some(p.accent) })
v.rect("navigation", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
