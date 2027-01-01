# 折叠面板

> 点击问题展开答案，再点一次即可收起。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#accordion) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L195)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.accordion

```blood
pub fn accordion<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, titles: [str], details: [str],
    open: Option<u64>, pick: |Option<u64>| -> Msg,
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `titles` | `[str]` | 按显示顺序排列的区段标题。 |
| `details` | `[str]` | 各标题对应的正文。 |
| `open` | `Option<u64>` | 用 .Some(index) 指定从 0 开始的索引，或用 .None 全部收起。 |
| `pick` | `\|Option<u64>\| -> Msg` | 将新的展开状态转为消息。 |

## 用法

保存 pick 返回的可选索引，即可一次展开一个区段或全部收起。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.accordion(mut v, p, "help", ["Offline use", "Updates"],
    ["Open saved files offline.", "Check for updates on launch."],
    s.expanded) { next => Msg.Expand(next) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
