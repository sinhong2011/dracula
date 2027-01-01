# 開關

> 開啟或關閉自動儲存。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#switch) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L39)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.toggle

```blood
pub fn toggle<Msg>(
    mut v: ui.View<Msg>, key: str, label: str, checked: bool, move action: Msg,
    spec: ToggleSpec,
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `label` | `str` | 供輔助技術讀取的開關名稱。 |
| `checked` | `bool` | 目前的開關狀態。 |
| `action` | `Msg` | 用於切換模型中布林值的訊息。 |
| `spec` | `ToggleSpec` | 軌道顏色、滑塊、尺寸、點擊區高度與停用狀態。 |

## 用法

在開關旁顯示說明文字，並將相同文字傳給 label，供螢幕閱讀器使用。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.toggle(mut v, "auto", "Save automatically", s.auto_save, Msg.Toggle,
    dracula.ToggleSpec { on: p.accent, off: p.line,
        thumb: if s.auto_save { p.on_accent } else { p.surface } })
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
