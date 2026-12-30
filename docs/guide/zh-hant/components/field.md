# 輸入框

> 輸入訊息後按 Enter 送出。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#field) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L154)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.field

```blood
pub fn field<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField,
    move submit: Msg, edit: |move ui.FieldChange| -> Msg,
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 輸入框本身的識別碼，可用來要求焦點。 |
| `hint` | `str` | 輸入框為空時顯示的提示文字。 |
| `model` | `ui.TextField` | 文字、選取範圍與輸入法組字狀態。 |
| `submit` | `Msg` | 完成組字後按 Enter 送出的訊息。 |
| `edit` | `\|move ui.FieldChange\| -> Msg` | 將每次編輯包裝成應用程式訊息。 |

## 用法

用 s.draft.apply_change 套用編輯。若另設送出按鈕，先確認 marked_line 為空，避免中斷組字。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.field(mut v, p, "text", "Type a message", s.draft, Msg.Submit) { move change =>
    Msg.Edit(move change)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
