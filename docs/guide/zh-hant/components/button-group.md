# 按鈕群組

> 用一組相連的按鈕縮小、重設或放大文字。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#button-group) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L5)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.button_group

```blood
pub fn button_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], press: |u64| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `labels` | `[str]` | 依顯示順序排列的指令名稱。 |
| `press` | `\|u64\| -> Msg` | 將從 0 開始的指令索引轉為訊息。 |

## 用法

將每個索引對應到一個指令。兩側按鈕每次調整 10 個百分點，重設會回到 100%。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.button_group(mut v, p, "zoom", ["Zoom out", "Reset", "Zoom in"]) {
    index => Msg.Zoom(index)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
