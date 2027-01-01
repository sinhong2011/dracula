# 单选组

> 点击选项或使用方向键选择通知频率。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#radio-group) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L89)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.radio_group

```blood
pub fn radio_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 按显示顺序排列的选项。 |
| `selected` | `u64` | 选中项的索引，从 0 开始。 |
| `pick` | `\|RadioPick\| -> Msg` | 将索引和焦点标识符转为消息。 |

## 用法

在 update 中保存 choice.index，调用 choice.focus(mut cmds)，让焦点移到选中的项目。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.radio_group(mut v, p, "frequency", ["Daily", "Weekly", "Monthly"],
    s.frequency) { choice => Msg.Frequency(choice) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
