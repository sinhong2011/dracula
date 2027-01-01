# 手風琴

> 點選問題展開答案，再點一次即可收合。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#accordion) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L195)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.accordion

```blood
pub fn accordion<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, titles: [str], details: [str],
    open: Option<u64>, pick: |Option<u64>| -> Msg,
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `titles` | `[str]` | 依顯示順序排列的區段標題。 |
| `details` | `[str]` | 各標題對應的內文。 |
| `open` | `Option<u64>` | 以 .Some(index) 指定從 0 開始的索引，或用 .None 全部收合。 |
| `pick` | `\|Option<u64>\| -> Msg` | 將新的展開狀態轉成訊息。 |

## 用法

儲存 pick 回傳的選擇性索引，即可一次展開一個區段或全部收合。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.accordion(mut v, p, "help", ["Offline use", "Updates"],
    ["Open saved files offline.", "Check for updates on launch."],
    s.expanded) { next => Msg.Expand(next) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
