# 行内提示

> 比较一般、成功和错误提示在页面中的样式。

Blood 0.0.26 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#notice) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L193)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.notice

```blood
pub fn notice<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `text` | `str` | 按可用宽度自动换行的消息。 |
| `tone` | `NoticeTone` | 可选 .Info、.Success、.Warning 或 .Error。 |

## 用法

每条提示使用不同的标识符。图标和颜色会配合提示类型，屏幕阅读器会等到适当时机再朗读。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.notice(mut v, p, "info", "Updates are available", .Info)
dracula.notice(mut v, p, "ok", "All files are up to date", .Success)
dracula.notice(mut v, p, "error", "Could not connect to the server", .Error)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
