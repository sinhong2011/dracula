# 色板选择器

> 点击色板或使用方向键选色，查看对应的十六进制色值。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#swatch-picker) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L7)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.swatch_picker

```blood
pub fn swatch_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, colors: [ui.Color], labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `colors` | `[ui.Color]` | 按显示顺序排列的颜色。 |
| `labels` | `[str]` | 每种颜色的无障碍名称。 |
| `selected` | `u64` | 所选颜色的索引，从 0 开始。 |
| `pick` | `\|RadioPick\| -> Msg` | 将选择结果转为带有 RadioPick 的消息。 |

## 用法

为每种颜色提供名称。在 update 中将 choice.index 存入 s.swatch，并调用 choice.focus(mut cmds)。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.swatch_picker(mut v, p, "colors",
    [p.accent, p.success, p.warning, p.danger, p.ink],
    ["Accent", "Success", "Warning", "Danger", "Text"],
    s.swatch) { choice => Msg.Swatch(choice) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
