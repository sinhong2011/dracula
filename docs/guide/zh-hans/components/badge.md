# 徽章

> 将草稿送审再发布，观察状态徽章的变化。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#badge) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L102)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.badge

```blood
pub fn badge<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `text` | `str` | 状态文字。 |
| `tone` | `NoticeTone` | 可选 .Info、.Success、.Warning 或 .Error。 |

## 用法

搭配简短的状态文字和颜色，让用户在难以分辨颜色时也能读懂状态。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.badge(mut v, p, "draft", "Draft", .Info)
dracula.badge(mut v, p, "review", "In review", .Warning)
dracula.badge(mut v, p, "published", "Published", .Success)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
