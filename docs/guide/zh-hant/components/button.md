# 按鈕

> 試按儲存、取消與刪除，比較三種按鈕樣式。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#button) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L114)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.action

```blood
pub fn action<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: ActionTone, move msg: Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `text` | `str` | 按鈕上的文字。 |
| `tone` | `ActionTone` | 可選 .Primary、.Plain、.Quiet 或 .Danger。 |
| `msg` | `Msg` | 啟用按鈕時送出的訊息。 |

## 用法

主要操作用 .Primary，刪除等操作用 .Danger。請在 update 處理各個訊息。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.action(mut v, p, "save", "Save", .Primary, Msg.Press(.Primary))
dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Press(.Plain))
dracula.action(mut v, p, "delete", "Delete", .Danger, Msg.Press(.Danger))
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
