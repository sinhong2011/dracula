# 开关

> 开启或关闭自动保存。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#switch) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L39)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.toggle

```blood
pub fn toggle<Msg>(
    mut v: ui.View<Msg>, key: str, label: str, checked: bool, move action: Msg,
    spec: ToggleSpec,
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `label` | `str` | 供辅助技术读取的开关名称。 |
| `checked` | `bool` | 当前的开关状态。 |
| `action` | `Msg` | 用于切换模型中布尔值的消息。 |
| `spec` | `ToggleSpec` | 轨道颜色、滑块、尺寸、点击区高度和禁用状态。 |

## 用法

在开关旁显示说明文字，并将相同文字传给 label，供屏幕阅读器使用。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.toggle(mut v, "auto", "Save automatically", s.auto_save, Msg.Toggle,
    dracula.ToggleSpec { on: p.accent, off: p.line,
        thumb: if s.auto_save { p.on_accent } else { p.surface } })
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
