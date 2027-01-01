# 进度环

> 按 +10 让圆弧顺时针延伸，按 −10 缩短圆弧。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#ring) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L4)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.progress_ring

```blood
pub fn progress_ring<Msg>(
    mut v: ui.View<Msg>, key: str, size: ui.Size, track: ui.Color, ink: ui.Color,
    value: f32, total: f32 = 1.0, width: f32 = 3.0, live: bool = false,
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `size` | `ui.Size` | 画布尺寸，单位为点。 |
| `track` | `ui.Color` | 未填充部分的颜色。 |
| `ink` | `ui.Color` | 已完成部分的颜色。 |
| `value` | `f32` | 完成量，单位与 total 相同。 |
| `total` | `f32` | 总量默认为 1.0。使用百分比时传入 100.0。 |
| `width` | `f32` | 线宽默认为 3.0 点。 |
| `live` | `bool` | 在 main 分支上，拖动期间或数值已有动画时传入 true。默认为 false。 |

## 用法

使用正方形画布可让四边留白一致。进度环会适应短边缩放，从顶端开始绘制。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.progress_ring(mut v, "ring", ui.Size { w: 80.0, h: 80.0 },
    p.line, p.accent, s.level.to_f32(), 100.0, 6.0)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
