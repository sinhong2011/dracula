# 任务列表

> 推进流程并查看完成数量。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#task-list) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L102)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.task_list

```blood
pub fn task_list<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, tasks: [ChatTask])
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `tasks` | `[ChatTask]` | 任务状态为 .Pending、.Running、.Done 或 .Failed。 |

## 用法

随进度更新 ChatTask，只有 .Done 计入完成数。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.task_list(mut v, p, "tasks", [
    dracula.ChatTask { label: "Read the brief", state: .Done },
    dracula.ChatTask { label: "Draft the notes", state: .Running },
    dracula.ChatTask { label: "Check the dates" }
])
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
