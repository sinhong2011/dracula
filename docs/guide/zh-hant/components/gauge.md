# 儀表

> 調整儲存空間用量，觀察半圓儀表的變化。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#gauge) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L210)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.gauge

```blood
pub fn gauge<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, value: f32, total: f32)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `size` | `ui.Size` | 繪圖尺寸，寬高至少各 12 點。 |
| `value` | `f32` | 目前數值，單位與 total 相同。 |
| `total` | `f32` | 刻度上限。 |

## 用法

讀數與總量需使用相同單位。若使用百分比，請將總量設為 100，並在儀表旁顯示讀數。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.gauge(mut v, p, "storage", ui.Size { w: 152.0, h: 92.0 },
    s.storage.to_f32(), 100.0)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
