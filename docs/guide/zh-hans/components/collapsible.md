# 可折叠区块

> 点击标题展开或隐藏文件详情。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#collapsible) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L204)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.collapsible

```blood
pub fn collapsible<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, detail: str, open: bool, move toggle: Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `title` | `str` | 始终可见的标题。 |
| `detail` | `str` | 展开时显示的内容。 |
| `open` | `bool` | 是否显示内容。 |
| `toggle` | `Msg` | 触发标题时发送的消息。 |

## 用法

在 update 收到 Msg.Details 时切换 s.details。折叠内容后，标题仍会显示。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.collapsible(mut v, p, "file", "File details", "Notes.txt · 24 KB",
    s.details, Msg.Details)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
