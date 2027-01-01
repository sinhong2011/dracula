# 評分

> 點選星星或使用方向鍵評分。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#rating) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L74)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.rating

```blood
pub fn rating<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, value: u64, lang: Locale, pick: |RadioPick| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `value` | `u64` | 填滿的星星數量，範圍為 0 到 5。 |
| `lang` | `Locale` | 供螢幕閱讀器朗讀的星級標籤語言。 |
| `pick` | `\|RadioPick\| -> Msg` | 索引代表 1 到 5 的分數，識別碼指向要聚焦的星星。 |

## 用法

用 0 表示尚未評分。在 update 將 choice.index 存為分數，再呼叫 choice.focus(mut cmds) 移動焦點。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.rating(mut v, p, "stars", s.stars, s.lang) { choice =>
    Msg.Stars(choice)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
