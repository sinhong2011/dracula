# 行內提示

> 比較一般、成功與錯誤提示在頁面中的樣式。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#notice) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L192)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.notice

```blood
pub fn notice<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `text` | `str` | 依可用寬度自動換行的訊息。 |
| `tone` | `NoticeTone` | 可選 .Info、.Success、.Warning 或 .Error。 |

## 用法

每則提示使用不同的識別碼。圖示與顏色會配合提示類型，螢幕閱讀器會等到適當時機再朗讀。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.notice(mut v, p, "info", "Updates are available", .Info)
dracula.notice(mut v, p, "ok", "All files are up to date", .Success)
dracula.notice(mut v, p, "error", "Could not connect to the server", .Error)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
