# 選單

> 試著在選單中切換語言。這只會改變範例中的選項，文件語言會保持不變。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#menu) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/menu.blood#L47)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.5.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.menu

```blood
pub fn menu<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], state: MenuState,
    spec: MenuSpec, send: |MenuChange| -> Msg,
)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 取得的主題色。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `labels` | `[str]` | 依顯示順序排列的選項。翻譯時請保留原本的順序。 |
| `state` | `MenuState` | 記錄選取項目的索引和選單開啟狀態。 |
| `spec` | `MenuSpec` | 位置與寬度，單位為點。觸發按鈕預設水平置中。 |
| `send` | `\|MenuChange\| -> Msg` | 將每次 MenuChange 轉成應用程式訊息。 |

## 用法

在模型中存放 dracula.MenuState，收到 Msg.Menu(change) 時呼叫 dracula.update_menu(mut app.state.menu, mut cmds, change)。使用上下鍵移動、Enter 選取、Esc 取消。

這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。

```blood
v.stack("picker", ui.Box.fixed(220.0, 166.0)) { mut v =>
    dracula.menu(mut v, p, "language", ["English", "繁體中文", "简体中文"],
        s.menu, dracula.MenuSpec {}) { change => Msg.Menu(change) }
}
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
