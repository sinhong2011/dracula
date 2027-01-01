# 分段控件

> 切换日、周、月三种范围。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#segmented) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L126)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.segmented

```blood
pub fn segmented<Msg>(mut v: ui.View<Msg>, key: str, labels: [str], values: [i32],
    selected: i32, spec: SegmentSpec, pick: |i32| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 按显示顺序排列的选项文字。 |
| `values` | `[i32]` | 按相同顺序为每个选项指定整数。 |
| `selected` | `i32` | 要突出显示的值。找不到时不选中任何项。 |
| `spec` | `SegmentSpec` | 各段宽度、颜色和字体。 |
| `pick` | `\|i32\| -> Msg` | 将选中的值转换为消息。 |

## 用法

每个选项配一个不重复的整数。切换语言时只更新文字，保留原值。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.segmented(mut v, "range", ["Day", "Week", "Month"], [0i32, 1i32, 2i32],
    s.range, dracula.SegmentSpec { cell: 78.0, track: p.canvas, text: p.ink,
        thumb: p.accent, selected: p.on_accent }) { value => Msg.Range(value) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
