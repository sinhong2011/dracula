# 进度跟踪

> 逐步完成账户设置，再重置流程。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#progress-tracker) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L140)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.progress_tracker

```blood
pub fn progress_tracker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], current: u64)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 按完成顺序排列的步骤名称。 |
| `current` | `u64` | 当前步骤的索引，从 0 开始。之前的步骤会标记为完成。 |

## 用法

步骤从 0 开始。将 s.step 设为标签总数即可标记所有步骤已完成。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.progress_tracker(mut v, p, "setup",
    ["Account", "Profile", "Review"], s.step)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
