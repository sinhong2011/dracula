# 步進器

> 將數量調整為 1 到 9，達到上下限時對應的按鈕會停用。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#stepper) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L22)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.stepper

```blood
pub fn stepper<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, value: i32, min: i32, max: i32,
    lang: Locale, change: |i32| -> Msg,
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `value` | `i32` | 目前的整數值。 |
| `min` | `i32` | 允許的最小值。 |
| `max` | `i32` | 允許的最大值。 |
| `lang` | `Locale` | 減少與增加按鈕的語言。 |
| `change` | `\|i32\| -> Msg` | 將新數值轉成訊息。 |

## 用法

步進器會計算下一個數值。直接將 change 傳回的數字存入模型即可。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.stepper(mut v, p, "quantity", s.quantity, 1, 9, s.lang) { value =>
    Msg.Quantity(value)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
