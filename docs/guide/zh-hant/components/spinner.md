# 載入指示器

> 暫停或繼續模擬同步。開啟減少動態效果時，指示器會保持靜止，文字仍會顯示同步狀態。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#spinner) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/loading.blood#L29)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.spinner

```blood
pub fn spinner<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `label` | `str` | 說明目前工作的文字。若旁邊已有說明，可傳入空字串。 |

## 用法

用簡短的文字說明執行中的工作。在 update 切換 s.paused，暫停時移除載入指示器。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
if s.paused {
    dracula.label(mut v, p, "paused", "Sync paused", .Muted)
} else {
    dracula.spinner(mut v, p, "sync", "Syncing files")
}
dracula.action(mut v, p, "toggle", if s.paused { "Resume" } else { "Pause" },
    .Plain, Msg.ToggleSync)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
