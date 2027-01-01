# 進度環

> 按 +10 讓圓弧順時針延伸，按 −10 縮短圓弧。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#ring) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L4)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.progress_ring

```blood
pub fn progress_ring<Msg>(
    mut v: ui.View<Msg>, key: str, size: ui.Size, track: ui.Color, ink: ui.Color,
    value: f32, total: f32 = 1.0, width: f32 = 3.0, live: bool = false,
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `size` | `ui.Size` | 畫布尺寸，單位為點。 |
| `track` | `ui.Color` | 未填滿部分的顏色。 |
| `ink` | `ui.Color` | 已完成部分的顏色。 |
| `value` | `f32` | 完成量，單位與 total 相同。 |
| `total` | `f32` | 總量預設為 1.0。使用百分比時傳入 100.0。 |
| `width` | `f32` | 線寬預設為 3.0 點。 |
| `live` | `bool` | 在 main 分支上，拖曳期間或數值已有動畫時傳入 true。預設為 false。 |

## 用法

使用正方形畫布可讓四邊留白一致。進度環會配合短邊縮放，從頂端開始繪製。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.progress_ring(mut v, "ring", ui.Size { w: 80.0, h: 80.0 },
    p.line, p.accent, s.level.to_f32(), 100.0, 6.0)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
