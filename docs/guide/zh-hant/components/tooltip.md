# 工具提示

> 將游標移到「儲存空間」、按 Tab 聚焦或輕觸按鈕，即可查看用量。按 Esc 關閉提示。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#tooltip) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/tooltip.blood#L46)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tooltip

```blood
pub fn tooltip<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, text: str, state: TooltipState,
    send: |TooltipState| -> Msg, trigger: |mut ui.View<Msg>| -> (),
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `text` | `str` | 簡短說明控制項的用途。傳入空字串可停用提示。 |
| `state` | `TooltipState` | 可為 Hidden、Visible 或 Dismissed。按 Esc 後，在按鈕內移動游標不會再次開啟提示。 |
| `send` | `\|TooltipState\| -> Msg` | 將提示狀態的變更轉成應用程式訊息。 |
| `trigger` | `\|mut ui.View<Msg>\| -> ()` | 繪製一個可聚焦的按鈕。保留原本操作，或讓說明按鈕送出 .Visible。 |

## 用法

初始狀態設為 dracula.TooltipState.Hidden。在 update 收到 Msg.Tip(state) 時，將 state 寫入 app.state.tip。按鈕上方需預留 40 點顯示提示。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.tooltip(mut v, p, "tip", "5 GB of 10 GB used", s.tip,
    { state => Msg.Tip(state) }) { mut v =>
    dracula.action(mut v, p, "storage", "Storage", .Plain, Msg.Tip(.Visible))
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
