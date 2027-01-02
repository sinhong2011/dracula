# 提问卡

> 使用鼠标或方向键选择答案。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#question-card) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L209)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.question_card

```blood
pub fn question_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, question: str, answers: [str],
    selected: Option<u64>, pick: |RadioPick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `question` | `str` | 选项上方的问题。 |
| `answers` | `[str]` | 按顺序显示的选项。 |
| `selected` | `Option<u64>` | 从零开始的索引或 .None。 |
| `pick` | `\|RadioPick\| -> Msg` | 将 RadioPick 转为消息。 |

## 用法

在 update 保存 .Some(pick.index) 并调用 pick.focus(mut cmds)。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.question_card(mut v, p, "where", "Where should I save it?",
    ["This device", "Shared folder"], s.choice) { pick => .Choose(pick) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
