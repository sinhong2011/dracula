# 對話氣泡

> 比較送出的訊息和回覆。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#chat-bubble) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L9)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.chat_bubble

```blood
pub fn chat_bubble<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, side: ChatSide, width: f32)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `text` | `str` | 訊息內容。 |
| `side` | `ChatSide` | 可選 .User 或 .Assistant。 |
| `width` | `f32` | 內容欄可用寬度，單位為點。 |

## 用法

串流更新文字時也要保留每則訊息的鍵。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.chat_bubble(mut v, p, "ask", "When are we free?", .User, width)
dracula.chat_bubble(mut v, p, "reply", "Thursday after lunch.", .Assistant, width)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
