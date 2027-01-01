# 搜尋框

> 輸入文字篩選檔案。按 Enter 選取第一筆結果，按 Esc 清空搜尋框。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#search-field) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L106)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.search_field

```blood
pub fn search_field<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField, lang: Locale,
    move submit: Msg, clear: |ui.Id| -> Msg, edit: |move ui.FieldChange| -> Msg,
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `hint` | `str` | 預留文字與無障礙名稱。 |
| `model` | `ui.TextField` | 搜尋文字、選取範圍與輸入法組字狀態。 |
| `lang` | `Locale` | 清除按鈕的語言。 |
| `submit` | `Msg` | 完成組字後按 Enter 送出的訊息。 |
| `clear` | `\|ui.Id\| -> Msg` | 將輸入框的焦點識別碼包裝成清除訊息。 |
| `edit` | `\|move ui.FieldChange\| -> Msg` | 將每次文字變更轉成訊息。 |

## 用法

用 s.query.apply_change 套用編輯。清除時呼叫 s.query.set("") 和 cmds.focus(id)。由應用程式決定如何篩選及送出結果。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.search_field(mut v, p, "search", "Search files", s.query, s.lang,
    Msg.Find, { id => Msg.ClearSearch(id) }) { move edit =>
    Msg.SearchEdit(move edit)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
