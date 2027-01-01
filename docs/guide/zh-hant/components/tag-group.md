# 標籤群組

> 同時選取多個標籤，也能逐一取消。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#tag-group) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L156)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tag_group

```blood
pub fn tag_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: [bool], pick: |u64| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `labels` | `[str]` | 依顯示順序排列的標籤簡稱。 |
| `selected` | `[bool]` | 每個標籤的選取狀態。 |
| `pick` | `\|u64\| -> Msg` | 將從 0 開始的標籤索引轉成訊息。 |

## 用法

依標籤順序儲存各自的布林值。只切換 pick 傳回的索引所對應的值。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.tag_group(mut v, p, "tags", ["Design", "Code", "Docs"],
    s.tags) { index => Msg.Tag(index) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
