# 訊息輸入列

> 撰寫回覆並在預覽內送出。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#composer) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/command_bar.blood#L140)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.composer

```blood
pub fn composer<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, hint: str,
    draft: ui.TextField, send: |move ComposerEvent| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `hint` | `str` | 提示文字與無障礙名稱。 |
| `draft` | `ui.TextField` | 文字編輯狀態。 |
| `send` | `\|move ComposerEvent\| -> Msg` | 將 ComposerEvent 轉為訊息。 |

## 用法

將 .Edit 套用至草稿。收到 .Send 時先複製文字，再清空草稿。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.composer(mut v, p, "reply", "Write a reply", s.draft) { move e => .Compose(move e) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
