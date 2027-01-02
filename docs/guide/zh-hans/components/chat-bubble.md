# 对话气泡

> 比较发出的消息和回复。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#chat-bubble) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L9)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.chat_bubble

```blood
pub fn chat_bubble<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, side: ChatSide, width: f32)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `text` | `str` | 消息内容。 |
| `side` | `ChatSide` | 可选 .User 或 .Assistant。 |
| `width` | `f32` | 内容栏可用宽度，单位为点。 |

## 用法

流式更新文字时也要保留每条消息的键。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.chat_bubble(mut v, p, "ask", "When are we free?", .User, width)
dracula.chat_bubble(mut v, p, "reply", "Thursday after lunch.", .Assistant, width)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
