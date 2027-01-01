# 進度追蹤

> 逐步完成帳戶設定，再重設流程。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#progress-tracker) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L140)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.progress_tracker

```blood
pub fn progress_tracker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], current: u64)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `labels` | `[str]` | 依完成順序排列的步驟名稱。 |
| `current` | `u64` | 目前步驟的索引，從 0 開始。之前的步驟會標為完成。 |

## 用法

步驟從 0 開始。將 s.step 設為標籤總數即可標記所有步驟已完成。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.progress_tracker(mut v, p, "setup",
    ["Account", "Profile", "Review"], s.step)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
