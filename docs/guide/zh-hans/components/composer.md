# 消息输入栏

> 撰写回复并在预览中发送。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#composer) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/command_bar.blood#L140)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.composer

```blood
pub fn composer<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, hint: str,
    draft: ui.TextField, send: |move ComposerEvent| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `hint` | `str` | 提示文字与无障碍名称。 |
| `draft` | `ui.TextField` | 文字编辑状态。 |
| `send` | `\|move ComposerEvent\| -> Msg` | 将 ComposerEvent 转为消息。 |

## 用法

将 .Edit 应用于草稿。收到 .Send 时先复制文字，再清空草稿。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.composer(mut v, p, "reply", "Write a reply", s.draft) { move e => .Compose(move e) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
