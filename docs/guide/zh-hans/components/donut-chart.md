# 环形图

> 比较个人和团队空间中各类文件的占比。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#donut-chart) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/insights.blood#L170)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.donut_chart

```blood
pub fn donut_chart<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, size: ui.Size, values: [u64])
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `size` | `ui.Size` | 绘图尺寸，宽高至少各 12 点。 |
| `values` | `[u64]` | 最多 64 个权重，依次循环使用强调、成功、警告和危险色。 |

## 用法

图例与扇区的顺序要一致。第一个扇区从顶端开始，其余按顺时针排列。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.donut_chart(mut v, p, "files", ui.Size { w: 92.0, h: 92.0 },
    [55u64, 30, 15])
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
