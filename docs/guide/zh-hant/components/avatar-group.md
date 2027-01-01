# 頭像群組

> 展開頭像群組，查看其餘成員的姓名縮寫。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#avatar-group) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L137)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.avatar_group

```blood
pub fn avatar_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, names: [str], limit: u64)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `names` | `[str]` | 依優先順序排列的成員姓名。 |
| `limit` | `u64` | 顯示剩餘人數前，最多顯示幾個頭像。 |

## 用法

依顯示順序傳入全名。將上限設為 3 即可顯示三個頭像和其餘人數。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.avatar_group(mut v, p, "team",
    ["Ada Chen", "Ben Lee", "Chloe Wu", "Dan Park", "Eva Lam"], 3u64)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
