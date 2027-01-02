# 任务行

> 将任务标为完成或重新打开。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#task-row) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L138)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.task_row

```blood
pub fn task_row<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, done: bool, move msg: Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `title` | `str` | 任务内容。 |
| `done` | `bool` | 当前完成状态。 |
| `msg` | `Msg` | 切换完成状态的消息。 |

## 用法

每项任务使用不同的键和消息。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.task_row(mut v, p, "draft", "Draft the intro", s.done[0], .Task(0))
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
