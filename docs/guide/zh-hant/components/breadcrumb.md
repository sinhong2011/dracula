# 麵包屑

> 點選上層資料夾，再重設路徑回到「相片」。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#breadcrumb) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L168)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.breadcrumb

```blood
pub fn breadcrumb<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], current: u64, pick: |u64| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `labels` | `[str]` | 從根目錄開始的各層名稱。 |
| `current` | `u64` | 目前位置的索引，從 0 開始。 |
| `pick` | `\|u64\| -> Msg` | 將目的地索引轉成訊息。 |

## 用法

在模型中保留完整路徑，更新目前索引即可顯示通往所選資料夾的路徑。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.breadcrumb(mut v, p, "path", ["Home", "Files", "Photos"],
    s.folder) { index => Msg.Folder(index) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
