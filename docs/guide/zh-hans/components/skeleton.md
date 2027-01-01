# 骨架屏

> 在加载中的骨架屏和完整个人资料之间切换。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#skeleton) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L119)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.skeleton

```blood
pub fn skeleton<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, lines: u64)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `lines` | `u64` | 头像旁的占位行数。设为 0 时隐藏骨架屏。 |

## 用法

让骨架屏与加载后的个人资料等高，避免周围的控件移位。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.skeleton(mut v, p, "placeholder", 3u64)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
