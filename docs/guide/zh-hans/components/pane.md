# 面板

> 重播内容面板向上滑动并淡入的效果。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#pane) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `effect` | `Effect` | .Pane 使用 300 毫秒的弹簧动画向上移动 10 点。 |
| `base` | `ui.Style` | 要应用动效的样式，默认为空的 ui.Style。 |
| `immediate_input` | `bool` | 设为 true 可跳过淡入，第一帧就能接受输入。 |

## 用法

面板内有自动聚焦的输入框时，将 immediate_input 设为 true，滑入期间就能打字。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
let style = dracula.animated(mut v, .Pane, ui.Style { bg: .Some(p.accent) })
v.rect("pane", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
