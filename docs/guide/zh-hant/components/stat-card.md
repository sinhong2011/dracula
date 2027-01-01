# 統計卡

> 切換兩週的活躍使用者人數，查看各週增減幅度。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#stat-card) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L78)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.stat_card

```blood
pub fn stat_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, spec: StatSpec)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `spec` | `StatSpec` | StatSpec 必須提供 title 和 value。設定 change 即可顯示徽章，tone 控制顏色，預設為 .Info。 |

## 用法

先設定數值和變化量的顯示格式，再依變化的意義選擇顏色。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
dracula.stat_card(mut v, p, "users", dracula.StatSpec {
    title: "Active users", value: "1,284", change: "+30.2%", tone: .Success
})
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
