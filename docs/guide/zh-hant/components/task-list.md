# 任務清單

> 推進流程並查看完成數量。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#task-list) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L102)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.task_list

```blood
pub fn task_list<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, tasks: [ChatTask])
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `tasks` | `[ChatTask]` | 任務狀態為 .Pending、.Running、.Done 或 .Failed。 |

## 用法

隨進度更新 ChatTask，只有 .Done 計入完成數。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.task_list(mut v, p, "tasks", [
    dracula.ChatTask { label: "Read the brief", state: .Done },
    dracula.ChatTask { label: "Draft the notes", state: .Running },
    dracula.ChatTask { label: "Check the dates" }
])
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
