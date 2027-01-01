# 列表框

> 点击选项或使用方向键、Home、End 选择文字大小。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#listbox) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L31)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.listbox

```blood
pub fn listbox<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: u64, pick: |RadioPick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 每个选项的名称。 |
| `selected` | `u64` | 选项索引，从 0 开始。 |
| `pick` | `\|RadioPick\| -> Msg` | 将 RadioPick 转为选择消息。 |

## 用法

在 update 中将 choice.index 存入 s.size_index，并调用 choice.focus(mut cmds) 让焦点随键盘移动。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.listbox(mut v, p, "sizes", ["Small", "Medium", "Large"],
    s.size_index) { choice => Msg.Size(choice) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
