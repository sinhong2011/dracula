# 時長選擇器

> 選擇任務所需時間。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#duration-picker) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L52)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.duration_picker

```blood
pub fn duration_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, minutes: [i32], selected: i32, pick: |i32| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `minutes` | `[i32]` | 大於零的分鐘數。 |
| `selected` | `i32` | 所選時長，單位為分鐘。 |
| `pick` | `\|i32\| -> Msg` | 將分鐘數轉為訊息。 |

## 用法

在 update 儲存所選分鐘數。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.duration_picker(mut v, p, "length", [15, 30, 60], s.minutes) { n => .Duration(n) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
