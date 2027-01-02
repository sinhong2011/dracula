# 时长选择器

> 选择任务所需时间。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#duration-picker) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L52)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.duration_picker

```blood
pub fn duration_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, minutes: [i32], selected: i32, pick: |i32| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `minutes` | `[i32]` | 大于零的分钟数。 |
| `selected` | `i32` | 所选时长，单位为分钟。 |
| `pick` | `\|i32\| -> Msg` | 将分钟数转为消息。 |

## 用法

在 update 保存所选分钟数。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.duration_picker(mut v, p, "length", [15, 30, 60], s.minutes) { n => .Duration(n) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
