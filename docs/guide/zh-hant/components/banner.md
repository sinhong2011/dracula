# 橫幅

> 關閉更新公告，再次顯示橫幅。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#banner) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L164)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.banner

```blood
pub fn banner<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone, lang: Locale, move close: Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `text` | `str` | 公告內容。 |
| `tone` | `NoticeTone` | 以 NoticeTone 指定圖示和顏色。 |
| `lang` | `Locale` | 關閉按鈕的語言。 |
| `close` | `Msg` | 關閉橫幅時送出的訊息。 |

## 用法

用 s.banner 控制顯示狀態。關閉時設為 false，有新版本時再顯示。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
if s.banner {
    dracula.banner(mut v, p, "updates", "Updates available", .Info, s.lang, Msg.Banner)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
