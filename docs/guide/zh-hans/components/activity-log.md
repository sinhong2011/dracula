# 活动记录

> 展开摘要查看读取过的文件。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#activity-log) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L36)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.activity_log

```blood
pub fn activity_log<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, summary: str, steps: [str],
    open: bool, move toggle: Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `summary` | `str` | 展开按钮标签。 |
| `steps` | `[str]` | 按顺序显示的步骤。 |
| `open` | `bool` | 是否显示详情。 |
| `toggle` | `Msg` | 切换时发出的消息。 |

## 用法

收到 .Details 时切换 s.details，每轮对话单独记录展开状态。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.activity_log(mut v, p, "log", "Read 2 files",
    ["src/calendar.ts", "src/calendar.test.ts"], s.details, .Details)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
