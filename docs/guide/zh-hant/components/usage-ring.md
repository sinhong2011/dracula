# 用量環

> 比較兩項資源的用量變化。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#usage-ring) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L212)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.usage_ring

```blood
pub fn usage_ring<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str, ratio: f32, ink: ui.Color)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `label` | `str` | 資源名稱。 |
| `ratio` | `f32` | 用量範圍為 0 到 1。 |
| `ink` | `ui.Color` | 進度環顏色。 |

## 用法

環形中央使用簡短的資源名稱。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.usage_ring(mut v, p, "cpu", "CPU", 0.62, p.warning)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
