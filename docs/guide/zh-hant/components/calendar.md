# 月曆

> 切換月份並比較每日工作量。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#calendar) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner.blood#L190)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.calendar

```blood
pub fn calendar<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, selected: PlanDate, levels: [f32], pick: |DatePick| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `selected` | `PlanDate` | 目前選取的日期。 |
| `levels` | `[f32]` | 從每月一日起的工作量，範圍 0 到 1。 |
| `pick` | `\|DatePick\| -> Msg` | 在 update 儲存 pick.date 並呼叫 pick.focus(mut cmds)。 |

## 用法

較矮的面板可改用參數相同的 dracula.calendar_compact。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.calendar(mut v, p, "month", s.date, [0.2, 0.8, 0.4]) { pick => .Date(pick) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
