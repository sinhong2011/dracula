# 分段選項

> 切換日、週、月三種範圍。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#segmented) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L125)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.segmented

```blood
pub fn segmented<Msg>(mut v: ui.View<Msg>, key: str, labels: [str], values: [i32],
    selected: i32, spec: SegmentSpec, pick: |i32| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `labels` | `[str]` | 依顯示順序排列的選項文字。 |
| `values` | `[i32]` | 依相同順序為每個選項指定整數。 |
| `selected` | `i32` | 要標示的值。找不到時不選取任何項目。 |
| `spec` | `SegmentSpec` | 各段寬度、顏色與字型。 |
| `pick` | `\|i32\| -> Msg` | 將選定的值轉換成訊息。 |

## 用法

每個選項配一個不重複的整數。切換語言時只更新文字，保留原值。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.segmented(mut v, "range", ["Day", "Week", "Month"], [0i32, 1i32, 2i32],
    s.range, dracula.SegmentSpec { cell: 78.0, track: p.canvas, text: p.ink,
        thumb: p.accent, selected: p.on_accent }) { value => Msg.Range(value) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
