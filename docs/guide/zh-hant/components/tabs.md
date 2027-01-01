# 分頁標籤

> 點選分頁標籤或使用方向鍵切換信箱。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#tabs) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L229)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tabs

```blood
pub fn tabs<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `labels` | `[str]` | 每個面板的標籤。 |
| `selected` | `u64` | 目前標籤的索引，從 0 開始。 |
| `pick` | `\|RadioPick\| -> Msg` | 將新索引和焦點識別碼轉成訊息。 |

## 用法

在 update 儲存 choice.index 並呼叫 choice.focus(mut cmds)。在標籤列下方繪製對應面板，將面板狀態保留在模型中。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
v.col("messages", ui.Box { gap: 12.0 }) { mut v =>
    dracula.tabs(mut v, p, "mail", ["Inbox", "Sent", "Drafts"],
        s.mailbox) { choice => Msg.Mailbox(choice) }
    let panels = ["3 new messages", "12 sent", "2 drafts"]
    dracula.label(mut v, p, "summary", panels[s.mailbox], .Body)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
