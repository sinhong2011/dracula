# 載入按鈕

> 試試模擬下載。只有選取的檔案會顯示進度，其他按鈕留在原位，等下載完成後即可使用。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#loading-button) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/loading.blood#L43)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.loading_button

```blood
pub fn loading_button<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, text: str, working: str,
    state: LoadingState, tone: ActionTone, move msg: Msg, context: str = "",
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `text` | `str` | 可用或停用時顯示的文字。 |
| `working` | `str` | 載入指示器旁的文字。按鈕會預留兩種狀態所需的寬度。 |
| `state` | `LoadingState` | 用 .Ready 接受操作、.Busy 標示執行中的工作、.Disabled 停用需等待的操作。 |
| `tone` | `ActionTone` | 可選 .Primary、.Plain、.Quiet 或 .Danger。 |
| `msg` | `Msg` | 按鈕可用時，按下後送出此訊息以開始工作。 |
| `context` | `str` | 選填。附加在無障礙名稱後的文字，例如用檔名區分多個下載按鈕。 |

## 用法

將下載中的檔案 ID 傳給 dracula.loading_state。在 update 中，閒置時才將 s.downloading 設為 .Some(id)，成功、失敗或取消時清空。若清單會重新排序，請使用固定 ID。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
let files = ["Notes.pdf", "Photos.zip", "Budget.csv"]
for id in 0u64..files.len() {
    v.row_ix(id, ui.Box { align: .Center }) { mut v =>
        dracula.paragraph(mut v, p, "name", files[id], .Body)
        let state = dracula.loading_state(s.downloading, id)
        dracula.loading_button(mut v, p, "download", "Download", "Downloading",
            state, .Primary, Msg.Download(id), files[id])
    }
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
