# 徽章

> 將草稿送審再發佈，觀察狀態徽章的變化。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#badge) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L102)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.badge

```blood
pub fn badge<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `text` | `str` | 狀態文字。 |
| `tone` | `NoticeTone` | 可選 .Info、.Success、.Warning 或 .Error。 |

## 用法

搭配簡短的狀態文字與顏色，讓使用者在難以分辨顏色時也能讀懂狀態。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.badge(mut v, p, "draft", "Draft", .Info)
dracula.badge(mut v, p, "review", "In review", .Warning)
dracula.badge(mut v, p, "published", "Published", .Success)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
