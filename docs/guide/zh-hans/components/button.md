# 按钮

> 试按保存、取消和删除，比较三种按钮样式。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#button) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L103)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.action

```blood
pub fn action<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: ActionTone, move msg: Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `text` | `str` | 按钮上的文字。 |
| `tone` | `ActionTone` | 可选 .Primary、.Plain、.Quiet 或 .Danger。 |
| `msg` | `Msg` | 激活按钮时发送的消息。 |

## 用法

主要操作用 .Primary，删除等操作用 .Danger。请在 update 中处理各条消息。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.action(mut v, p, "save", "Save", .Primary, Msg.Press(.Primary))
dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Press(.Plain))
dracula.action(mut v, p, "delete", "Delete", .Danger, Msg.Press(.Danger))
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
