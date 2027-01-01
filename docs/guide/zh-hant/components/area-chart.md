# 面積圖

> 比較今年和去年每月的使用者人數。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#area-chart) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L106)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.area_chart

```blood
pub fn area_chart<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64])
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `size` | `ui.Size` | 繪圖尺寸，寬高至少各 12 點。 |
| `values` | `[u64]` | 按顯示順序傳入最多 64 筆資料，以最大值決定比例。 |

## 用法

依時間先後傳入等間隔的樣本。範例中每個點都代表一個月的活躍使用者人數。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.area_chart(mut v, p, "users", ui.Size { w: 240.0, h: 92.0 },
    [32u64, 45, 42, 68, 63, 79, 75, 94, 88, 106, 113, 124])
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
