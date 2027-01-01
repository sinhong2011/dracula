# 可收合區塊

> 按一下標題來展開或隱藏檔案詳情。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#collapsible) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L204)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.collapsible

```blood
pub fn collapsible<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, detail: str, open: bool, move toggle: Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `title` | `str` | 持續顯示的標題。 |
| `detail` | `str` | 展開時顯示的內容。 |
| `open` | `bool` | 是否顯示內容。 |
| `toggle` | `Msg` | 觸發標題時送出的訊息。 |

## 用法

在 update 收到 Msg.Details 時切換 s.details。收合內容後，標題仍會顯示。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.collapsible(mut v, p, "file", "File details", "Notes.txt · 24 KB",
    s.details, Msg.Details)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
