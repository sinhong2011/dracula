# 控件

> 切换同一控件的颜色与圆角半径。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#control) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.animated

```blood
pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `effect` | `Effect` | .Control 使用 180 毫秒的弹簧动画切换样式，入场时没有位移。 |
| `base` | `ui.Style` | 用 bg 和 radius 指定目标颜色和圆角半径。 |
| `immediate_input` | `bool` | 此预设本身就会跳过入场淡入。 |

## 用法

更改样式时保留相同的标识符。若换成新控件，就无法从原来的形状和颜色开始过渡。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
let ink = if s.rounded { p.success } else { p.accent }
let style = dracula.animated(mut v, .Control, ui.Style {
    bg: .Some(ink), radius: if s.rounded { 26.0 } else { 10.0 }
})
v.rect("control", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
