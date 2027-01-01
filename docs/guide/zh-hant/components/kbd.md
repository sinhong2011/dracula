# 鍵帽

> 切換 Windows 和 macOS 的快捷鍵標示。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#kbd) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L42)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.kbd

```blood
pub fn kbd<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, keys: [str])
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `keys` | `[str]` | 依閱讀順序排列的按鍵名稱，每個鍵帽一個。 |

## 用法

每個按鍵傳入一個標籤。請在應用程式中另外註冊快捷鍵。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.kbd(mut v, p, "shortcut", ["Ctrl", "Shift", "P"])
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
