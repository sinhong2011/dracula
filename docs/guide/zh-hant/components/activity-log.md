# 活動記錄

> 展開摘要查看讀取過的檔案。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#activity-log) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L36)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.activity_log

```blood
pub fn activity_log<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, summary: str, steps: [str],
    open: bool, move toggle: Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `summary` | `str` | 展開按鈕標籤。 |
| `steps` | `[str]` | 依序顯示的步驟。 |
| `open` | `bool` | 是否顯示詳細資料。 |
| `toggle` | `Msg` | 切換時送出的訊息。 |

## 用法

收到 .Details 時切換 s.details，每輪對話各自記錄展開狀態。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.activity_log(mut v, p, "log", "Read 2 files",
    ["src/calendar.ts", "src/calendar.test.ts"], s.details, .Details)
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
