# 工具提示

> 将鼠标移到“存储空间”、按 Tab 聚焦或轻触按钮，即可查看用量。按 Esc 关闭提示。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#tooltip) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/tooltip.blood#L46)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tooltip

```blood
pub fn tooltip<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, text: str, state: TooltipState,
    send: |TooltipState| -> Msg, trigger: |mut ui.View<Msg>| -> (),
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `text` | `str` | 简短说明控件的用途。传入空字符串可停用提示。 |
| `state` | `TooltipState` | 可为 Hidden、Visible 或 Dismissed。按 Esc 后，在按钮内移动鼠标不会再次打开提示。 |
| `send` | `\|TooltipState\| -> Msg` | 将提示状态的变化转为应用消息。 |
| `trigger` | `\|mut ui.View<Msg>\| -> ()` | 绘制一个可聚焦的按钮。保留原本操作，或让帮助按钮发送 .Visible。 |

## 用法

初始状态设为 dracula.TooltipState.Hidden。在 update 收到 Msg.Tip(state) 时，将 state 写入 app.state.tip。按钮上方需预留 40 点显示提示。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.tooltip(mut v, p, "tip", "5 GB of 10 GB used", s.tip,
    { state => Msg.Tip(state) }) { mut v =>
    dracula.action(mut v, p, "storage", "Storage", .Plain, Msg.Tip(.Visible))
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
