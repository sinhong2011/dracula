# 核准卡

> 檢視逐行差異，決定是否允許修改。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#approval-card) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L160)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.approval_card

```blood
pub fn approval_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, file: str,
    lines: [DiffLine], decide: |Approval| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `title` | `str` | 核准提示。 |
| `file` | `str` | 顯示的路徑。 |
| `lines` | `[DiffLine]` | 前後文、新增和刪除的行。 |
| `decide` | `\|Approval\| -> Msg` | 將 .Reject 或 .AllowOnce 轉為訊息。 |

## 用法

預覽只記錄決定。套用前請在應用程式驗證待處理的變更。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.approval_card(mut v, p, "edit", "Apply this edit?", "src/theme.ts", [
    dracula.DiffLine { kind: .Removed, number: 9, text: "radius = 8" },
    dracula.DiffLine { kind: .Added, number: 9, text: "radius = 12" }
]) { answer => .Decide(answer) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
