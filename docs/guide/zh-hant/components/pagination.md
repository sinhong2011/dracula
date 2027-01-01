# 分頁

> 點選頁碼直接跳頁，或用箭頭逐頁瀏覽。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#pagination) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L197)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.pagination

```blood
pub fn pagination<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, page: u64, total: u64, lang: Locale, pick: |u64| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `page` | `u64` | 目前頁碼，從 1 開始。 |
| `total` | `u64` | 總頁數。 |
| `lang` | `Locale` | 分頁控制項使用的語言。 |
| `pick` | `\|u64\| -> Msg` | 將目標頁碼轉成訊息。 |

## 用法

頁碼從 1 開始。在 update 儲存所選頁碼，再載入該頁的資料。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.pagination(mut v, p, "pages", s.page, 5u64, s.lang) { number =>
    Msg.Page(number)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
