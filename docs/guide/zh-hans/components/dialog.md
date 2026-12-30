# 对话框

> 打开对话框，选择确认或取消。

Blood 0.0.26 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#dialog) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L90)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.floating_panel

```blood
pub fn floating_panel<Msg>(
    mut v: ui.View<Msg>, layer: str, key: str, box: ui.Box, spec: PanelSpec,
    move backdrop: Backdrop<Msg>, body: |mut ui.View<Msg>| -> (),
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `layer` | `str` | 浮层和背景遮罩的标识符。 |
| `key` | `str` | 浮层中 position 节点下的面板标识符。 |
| `box` | `ui.Box` | 面板的尺寸、间距和样式。 |
| `spec` | `PanelSpec` | 位置、滚动、遮罩和阴影。默认居中。 |
| `backdrop` | `Backdrop<Msg>` | 使用 .Dialog 拦截面板后方的点击。 |
| `body` | `\|mut ui.View<Msg>\| -> ()` | 在此绘制对话框内容和操作按钮。 |

## 用法

在堆叠中显示对话框，打开时禁用背景控件，关闭后将焦点还给原按钮。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
let style = v.style(ui.Style { bg: .Some(p.surface), radius: 16.0 })
dracula.floating_panel(mut v, "layer", "panel",
    ui.Box { style, w: .Fixed(380.0), pad: ui.Insets.all(24.0) },
    dracula.PanelSpec {}, .Dialog) { mut v =>
    dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Close(false))
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
