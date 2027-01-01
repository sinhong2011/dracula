# 對話框

> 開啟對話框，選擇確認或取消。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#dialog) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L90)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.floating_panel

```blood
pub fn floating_panel<Msg>(
    mut v: ui.View<Msg>, layer: str, key: str, box: ui.Box, spec: PanelSpec,
    move backdrop: Backdrop<Msg>, body: |mut ui.View<Msg>| -> (),
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `layer` | `str` | 浮層與背景遮罩的識別碼。 |
| `key` | `str` | 浮層中 position 節點下的面板識別碼。 |
| `box` | `ui.Box` | 面板的尺寸、間距與樣式。 |
| `spec` | `PanelSpec` | 位置、捲動、遮罩與陰影。預設置中。 |
| `backdrop` | `Backdrop<Msg>` | 使用 .Dialog 攔截面板後方的點擊。 |
| `body` | `\|mut ui.View<Msg>\| -> ()` | 在此繪製對話框內容與操作按鈕。 |

## 用法

在堆疊中顯示對話框，開啟時停用背景控制項，關閉後將焦點還給原按鈕。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
let style = v.style(ui.Style { bg: .Some(p.surface), radius: 16.0 })
dracula.floating_panel(mut v, "layer", "panel",
    ui.Box { style, w: .Fixed(380.0), pad: ui.Insets.all(24.0) },
    dracula.PanelSpec {}, .Dialog) { mut v =>
    dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Close(false))
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
