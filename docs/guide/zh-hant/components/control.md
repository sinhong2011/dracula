# 控制項

> 切換同一控制項的顏色與圓角半徑。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#control) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `effect` | `Effect` | .Control 使用 180 毫秒的彈簧動畫切換樣式，進場時沒有位移。 |
| `base` | `ui.Style` | 用 bg 和 radius 指定目標顏色與圓角半徑。 |
| `immediate_input` | `bool` | 此預設本身就會略過進場淡入。 |

## 用法

變更樣式時保留相同的識別碼。若換成新控制項，就無法從原本的形狀與顏色開始過渡。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
let ink = if s.rounded { p.success } else { p.accent }
let style = dracula.animated(mut v, .Control, ui.Style {
    bg: .Some(ink), radius: if s.rounded { 26.0 } else { 10.0 }
})
v.rect("control", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
