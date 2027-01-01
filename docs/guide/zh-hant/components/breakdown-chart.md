# 占比圖

> 比較專注工作、會議與行政事務各占多少時間。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#breakdown-chart) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L179)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.breakdown_chart

```blood
pub fn breakdown_chart<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64])
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `size` | `ui.Size` | 繪圖尺寸，寬高至少各 12 點。 |
| `values` | `[u64]` | 最多 64 個權重，依序循環使用強調、成功、警告和危險色。 |

## 用法

切換日期時保留分類順序，讓每段顏色保持一致。請在圖例中標明各類占比。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.breakdown_chart(mut v, p, "time", ui.Size { w: 220.0, h: 24.0 },
    [60u64, 25, 15])
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
