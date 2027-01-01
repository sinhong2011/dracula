# 滑块

> 拖动滑块或用方向键调整百分比。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#slider) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L44)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.percent_slider

```blood
pub fn percent_slider<Msg>(mut v: ui.View<Msg>, key: str, label: str, value: i32,
    live: bool, spec: PercentSpec, change: |PercentChange| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `label` | `str` | 供辅助技术读取的滑块名称。 |
| `value` | `i32` | 整数百分比，限制在 0 到 100 之间。 |
| `live` | `bool` | 拖动时为 true，松开或取消时设为 false。 |
| `spec` | `PercentSpec` | 宽度、颜色，以及可选的刻度与滚轮输入。 |
| `change` | `\|PercentChange\| -> Msg` | 将 .Set、.Drag 或 .Wheel 转换为消息。 |

## 用法

保存 .Drag 的两个字段。下次绘制时传回 live，让滑块在拖动时紧跟指针。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.percent_slider(mut v, "level", "Slider", s.level, s.live,
    dracula.PercentSpec { width: 220.0, track: p.line, fill: p.accent }) { change =>
    Msg.Slide(change)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
