# 色票選擇器

> 點選色票或用方向鍵選色，查看對應的十六進位色碼。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#swatch-picker) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L7)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.swatch_picker

```blood
pub fn swatch_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, colors: [ui.Color], labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `colors` | `[ui.Color]` | 按顯示順序排列的顏色。 |
| `labels` | `[str]` | 每個顏色的無障礙名稱。 |
| `selected` | `u64` | 已選顏色的索引，從 0 開始。 |
| `pick` | `\|RadioPick\| -> Msg` | 將選取結果轉為帶有 RadioPick 的訊息。 |

## 用法

為每個顏色提供名稱。在 update 中將 choice.index 存入 s.swatch，並呼叫 choice.focus(mut cmds)。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.swatch_picker(mut v, p, "colors",
    [p.accent, p.success, p.warning, p.danger, p.ink],
    ["Accent", "Success", "Warning", "Danger", "Text"],
    s.swatch) { choice => Msg.Swatch(choice) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
