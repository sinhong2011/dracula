# 按钮组

> 用一组相连的按钮缩小、重置或放大文字。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#button-group) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L5)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.button_group

```blood
pub fn button_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], press: |u64| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 按显示顺序排列的命令名称。 |
| `press` | `\|u64\| -> Msg` | 将从 0 开始的命令索引转为消息。 |

## 用法

将每个索引对应到一条命令。两侧按钮每次调整 10 个百分点，重置会回到 100%。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.button_group(mut v, p, "zoom", ["Zoom out", "Reset", "Zoom in"]) {
    index => Msg.Zoom(index)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
