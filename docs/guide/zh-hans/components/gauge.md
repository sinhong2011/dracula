# 仪表

> 调整存储空间用量，观察半圆仪表的变化。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#gauge) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L210)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.gauge

```blood
pub fn gauge<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, value: f32, total: f32)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `size` | `ui.Size` | 绘图尺寸，宽高至少各 12 点。 |
| `value` | `f32` | 当前数值，单位与 total 相同。 |
| `total` | `f32` | 刻度上限。 |

## 用法

读数与总量需使用相同单位。若使用百分比，请将总量设为 100，并在仪表旁显示读数。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.gauge(mut v, p, "storage", ui.Size { w: 152.0, h: 92.0 },
    s.storage.to_f32(), 100.0)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
