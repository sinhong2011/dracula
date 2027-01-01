# 核取方塊

> 選擇電子郵件更新、推播通知，或同時開啟兩者。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#checkbox) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L51)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.checkbox

```blood
pub fn checkbox<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str, checked: bool, move msg: Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `label` | `str` | 畫面與螢幕閱讀器共用的標籤。 |
| `checked` | `bool` | 設為 true 時顯示勾號。 |
| `msg` | `Msg` | 切換選項時送出的訊息。 |

## 用法

每個選項各用一個布林值。使用者點選方塊或文字時，在 update 切換對應的值。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
v.col("alerts", ui.Box { gap: 4.0 }) { mut v =>
    dracula.checkbox(mut v, p, "email", "Email updates", s.email, Msg.Email)
    dracula.checkbox(mut v, p, "push", "Push notifications", s.push, Msg.Push)
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
