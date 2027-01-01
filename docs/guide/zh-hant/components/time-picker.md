# 時間選擇器

> 分別調整每日提醒的小時和分鐘。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#time-picker) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L91)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.time_picker

```blood
pub fn time_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, minutes: u64, lang: Locale, pick: |u64| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `minutes` | `u64` | 從午夜起算的分鐘數，以 24 小時循環。 |
| `lang` | `Locale` | 四個按鈕名稱的語言。 |
| `pick` | `\|u64\| -> Msg` | 將新時間的分鐘數轉為訊息。 |

## 用法

用 s.minutes 記錄自午夜起算的分鐘數。上午 9:30 對應 570，收到 Msg.Time 時儲存新值。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.time_picker(mut v, p, "time", s.minutes, s.lang) { minutes =>
    Msg.Time(minutes)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
