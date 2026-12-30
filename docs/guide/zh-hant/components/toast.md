# 短暫通知

> 顯示儲存確認通知，2.4 秒後自動清除。

Blood 0.0.26 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#toast) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/app.blood#L39)

## 安裝方式

透過 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 執行 `dracula gallery`，或[加入 Git 相依套件](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## dracula.App.flash

```blood
pub fn App.flash<S>(mut app: App<S>, text: str, error: bool = false, ms: u64 = 2400)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `app` | `App<S>` | 儲存這則訊息的應用程式實例。 |
| `text` | `str` | 要顯示的訊息。傳入空字串即可清除。 |
| `error` | `bool` | 設為 true 可將訊息標為錯誤。 |
| `ms` | `u64` | 顯示時間預設為 2400 毫秒。設為零會持續顯示。 |

## 用法

在 update 呼叫 app.flash，在 draw 用 dracula.notice 顯示 app.message。新通知會取代前一則。

在 `update` 中透過可變的 app 呼叫此方法。

```blood
app.flash("Your changes are saved")
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
