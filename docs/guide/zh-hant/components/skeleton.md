# 骨架畫面

> 在載入中的骨架畫面和完整個人資料之間切換。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#skeleton) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L119)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.skeleton

```blood
pub fn skeleton<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, lines: u64)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `lines` | `u64` | 頭像旁的佔位行數。設為 0 時隱藏骨架畫面。 |

## 用法

讓骨架畫面與載入後的個人資料等高，避免周圍的控制項移位。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.skeleton(mut v, p, "placeholder", 3u64)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
