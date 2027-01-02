# 用量环

> 比较两项资源的用量变化。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#usage-ring) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L212)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.usage_ring

```blood
pub fn usage_ring<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str, ratio: f32, ink: ui.Color)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `label` | `str` | 资源名称。 |
| `ratio` | `f32` | 用量范围为 0 到 1。 |
| `ink` | `ui.Color` | 进度环颜色。 |

## 用法

环形中央使用简短的资源名称。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.usage_ring(mut v, p, "cpu", "CPU", 0.62, p.warning)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
