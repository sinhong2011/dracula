# 空状态

> 添加示例文件，再将它移除以返回空状态。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#empty-state) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L93)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.empty_state

```blood
pub fn empty_state<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, detail: str)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `title` | `str` | 简要说明当前缺少什么。 |
| `detail` | `str` | 建议的下一步操作。 |

## 用法

说明下一步操作。添加第一个文件时，改为显示文件内容。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.empty_state(mut v, p, "empty", "No files yet", "Add a file to get started.")
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
