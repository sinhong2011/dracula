# 提問卡

> 使用滑鼠或方向鍵選擇答案。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#question-card) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L209)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.question_card

```blood
pub fn question_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, question: str, answers: [str],
    selected: Option<u64>, pick: |RadioPick| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `question` | `str` | 選項上方的問題。 |
| `answers` | `[str]` | 依序顯示的選項。 |
| `selected` | `Option<u64>` | 從零起算的索引或 .None。 |
| `pick` | `\|RadioPick\| -> Msg` | 將 RadioPick 轉為訊息。 |

## 用法

在 update 儲存 .Some(pick.index) 並呼叫 pick.focus(mut cmds)。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.question_card(mut v, p, "where", "Where should I save it?",
    ["This device", "Shared folder"], s.choice) { pick => .Choose(pick) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
