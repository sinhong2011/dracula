# 命令栏

> 筛选命令并执行本地操作。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#command-bar) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/command_bar.blood#L53)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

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

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `hint` | `str` | 提示文字与无障碍名称。 |
| `bar` | `CommandBar` | 查询和当前结果。 |
| `items` | `[CommandItem]` | 具有固定 ID 的命令。 |
| `send` | `\|move CommandEvent\| -> Msg` | 将 CommandEvent 转为消息。 |

## 用法

在 update 处理 .Run 和 .Dismiss，其他事件交给 CommandBar.apply。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.command_bar(mut v, p, "search", "Find a command", s.commands, [
    dracula.CommandItem { id: 1, title: "Files", icon: .Document },
    dracula.CommandItem { id: 2, title: "Settings", icon: .Gear }
]) { move e => .Command(move e) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
