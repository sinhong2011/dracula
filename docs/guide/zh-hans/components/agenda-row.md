# 日程行

> 查看日程并标为完成。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#agenda-row) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner_tasks.blood#L160)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.agenda_row

```blood
pub fn agenda_row<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, item: AgendaItem, move msg: Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `item` | `AgendaItem` | 时间、标题、说明与完成状态。 |
| `msg` | `Msg` | 切换完成状态的消息。 |

## 用法

按用户语言设置时间和详情格式。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.agenda_row(mut v, p, "review", dracula.AgendaItem {
    time: "13:00", title: "Design review", detail: "30 min", done: s.done[1]
}, .Task(1))
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
