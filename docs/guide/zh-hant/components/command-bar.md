# 指令列

> 篩選指令並執行本機操作。

Blood 0.0.30 · [互動範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#command-bar) · [原始碼](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/command_bar.blood#L53)

## 安裝方式

此範例需使用[原始碼套件](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)，v0.6.0 下載版尚未收錄。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.command_bar

```blood
pub fn command_bar<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, hint: str, bar: CommandBar,
    items: [CommandItem], send: |move CommandEvent| -> Msg)
```

| 參數 | 型別 | 說明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 傳入 draw 的目前檢視。 |
| `p` | `Palette` | 透過 a.theme().palette(lang) 取得色盤。 |
| `key` | `str` | 在父層中保持不變的識別碼。 |
| `hint` | `str` | 提示文字與無障礙名稱。 |
| `bar` | `CommandBar` | 查詢與目前結果。 |
| `items` | `[CommandItem]` | 具有固定 ID 的指令。 |
| `send` | `\|move CommandEvent\| -> Msg` | 將 CommandEvent 轉為訊息。 |

## 用法

在 update 處理 .Run 和 .Dismiss，其他事件交給 CommandBar.apply。

在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。

```blood
dracula.command_bar(mut v, p, "search", "Find a command", s.commands, [
    dracula.CommandItem { id: 1, title: "Files", icon: .Document },
    dracula.CommandItem { id: 2, title: "Settings", icon: .Gear }
]) { move e => .Command(move e) }
```

[桌面版範例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 範例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部元件](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)
