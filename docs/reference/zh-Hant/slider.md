# Dracula · 滑桿 · Slider · v0.5.0 與 `main`

拖曳滑塊或用方向鍵調整百分比。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#slider) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L44)

透過 [CLI](https://sinhong2011.github.io/dracula/#install) 執行 `dracula gallery`，或[加入 Git 相依套件](https://github.com/sinhong2011/dracula/blob/main/docs/package.md)。

## dracula.percent_slider

```blood
pub fn percent_slider<Msg>(mut v: ui.View<Msg>, key: str, label: str, value: i32,
    live: bool, spec: PercentSpec, change: |PercentChange| -> Msg)
```

- `v` (`ui.View<Msg>`) 傳入 draw 的目前檢視。
- `key` (`str`) 在父層中保持不變的識別碼。
- `label` (`str`) 供輔助技術讀取的滑桿名稱。
- `value` (`i32`) 整數百分比，限制在 0 到 100 之間。
- `live` (`bool`) 拖曳時為 true，放開或取消時設為 false。
- `spec` (`PercentSpec`) 寬度、顏色，以及選用的刻度與滾輪輸入。
- `change` (`|PercentChange| -> Msg`) 將 .Set、.Drag 或 .Wheel 轉換成訊息。

## 用法

儲存 .Drag 的兩個欄位。下次繪製時傳回 live，讓滑塊在拖曳時緊跟指標。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.percent_slider(mut v, "level", "Slider", s.level, s.live,
    dracula.PercentSpec { width: 220.0, track: p.line, fill: p.accent }) { change =>
    Msg.Slide(change)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
