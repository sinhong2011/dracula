# 趋势图

> 切换时间范围，比较 17 个样本的峰值。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#sparkline) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L37)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.sparkline

```blood
pub fn sparkline<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size, samples: [u64], color: ui.Color, count: u64)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `size` | `ui.Size` | 图表的宽度和高度，单位为点。 |
| `samples` | `[u64]` | 按绘制顺序排列的数值，以峰值决定比例。 |
| `color` | `ui.Color` | 折线与下方渐变使用的颜色。 |
| `count` | `u64` | 预期样本数，请使用 2 到 65 个点。 |

## 用法

让 count 与样本数一致。数据不完整时只会画出水平基线。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.sparkline(mut v, "trend", ui.Size { w: 280.0, h: 96.0 },
    [12u64, 23, 17, 29, 42, 30, 38, 32, 28, 39, 51, 38, 49, 45, 64, 58, 77],
    p.accent, 17)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
