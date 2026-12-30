# 双向柱状图

> 沿着同一条中轴比较传入与传出流量。

Blood 0.0.26 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#bars) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L73)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.mirrored_bars

```blood
pub fn mirrored_bars<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size,
    upper: [u64], lower: [u64], colors: BarColors, count: u64, active: bool = true)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `size` | `ui.Size` | 图表的宽度和高度，单位为点。 |
| `upper` | `[u64]` | 从中轴向上延伸的数值。 |
| `lower` | `[u64]` | 从中轴向下延伸的数值。 |
| `colors` | `BarColors` | 两组柱子、底轨和中轴的颜色。 |
| `count` | `u64` | 每组数据的预期长度。 |
| `active` | `bool` | 默认为 true。设为 false 时只显示网格。 |

## 用法

按索引配对上下两组数据。两者共用峰值，数值相同的柱子会等长。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.mirrored_bars(mut v, "traffic", ui.Size { w: 280.0, h: 96.0 },
    [24u64, 14, 38, 28, 26, 16, 12, 22, 28, 37, 30, 22, 17, 15, 8, 12, 14, 10,
        7, 11, 16, 28, 22, 29, 37, 32, 30, 45, 48, 37, 40, 28, 31, 21, 19, 10],
    [12u64, 16, 25, 18, 31, 15, 19, 25, 21, 30, 14, 11, 9, 17, 28, 19, 15, 12,
        18, 13, 20, 17, 11, 32, 24, 23, 17, 19, 12, 16, 29, 32, 25, 18, 12, 8],
    dracula.BarColors { upper: p.accent, lower: p.warning,
        track: p.canvas, axis: p.surface }, 36)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
