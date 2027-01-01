# 热力图

> 查看两个项目在 48 天内的提交活动。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#heatmap) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L188)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.heatmap

```blood
pub fn heatmap<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64], columns: u64)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `size` | `ui.Size` | 绘图尺寸，宽高至少各 12 点。 |
| `values` | `[u64]` | 按显示顺序传入最多 64 条数据，以最大值确定比例。 |
| `columns` | `u64` | 每行的格数，设为 0 时不绘制。 |

## 用法

逐行传入数值。每行 12 列，48 条数据正好填满四行。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.heatmap(mut v, p, "activity", ui.Size { w: 240.0, h: 92.0 },
    [0u64, 1, 3, 0, 2, 4, 1, 0, 4, 5, 3, 2,
     1, 2, 0, 1, 5, 3, 2, 4, 2, 5, 4, 3,
     3, 1, 0, 2, 3, 4, 0, 1, 3, 4, 1, 2,
     1, 0, 3, 4, 1, 2, 3, 0, 1, 3, 5, 4], 12u64)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
