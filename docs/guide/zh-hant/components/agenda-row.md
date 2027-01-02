# 行程列

> 查看行程並標為完成。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#agenda-row) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L160)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.agenda_row

```blood
pub fn agenda_row<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, item: AgendaItem, move msg: Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `item` | `AgendaItem` | 時間、標題、說明與完成狀態。 |
| `msg` | `Msg` | 切換完成狀態的訊息。 |

## 用法

依使用者語言設定時間和詳細資料格式。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.agenda_row(mut v, p, "review", dracula.AgendaItem {
    time: "13:00", title: "Design review", detail: "30 min", done: s.done[1]
}, .Task(1))
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
