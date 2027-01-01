# 选项卡

> 点击选项卡或使用方向键切换邮箱。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#tabs) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L229)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tabs

```blood
pub fn tabs<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 每个面板的标签。 |
| `selected` | `u64` | 当前选项卡的索引，从 0 开始。 |
| `pick` | `\|RadioPick\| -> Msg` | 将新索引和焦点标识符转为消息。 |

## 用法

在 update 中保存 choice.index 并调用 choice.focus(mut cmds)。在选项卡下方绘制对应面板，将面板状态保留在模型中。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
v.col("messages", ui.Box { gap: 12.0 }) { mut v =>
    dracula.tabs(mut v, p, "mail", ["Inbox", "Sent", "Drafts"],
        s.mailbox) { choice => Msg.Mailbox(choice) }
    let panels = ["3 new messages", "12 sent", "2 drafts"]
    dracula.label(mut v, p, "summary", panels[s.mailbox], .Body)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
