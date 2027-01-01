# 头像

> 切换人物，查看圆形头像中的姓名缩写。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#avatar) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L119)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.avatar

```blood
pub fn avatar<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, initials: str, name: str, size: f32)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `initials` | `str` | 圆形内的简短文字。 |
| `name` | `str` | 供辅助技术读取的全名。 |
| `size` | `f32` | 直径，单位为点。 |

## 用法

分别提供缩写和全名，方便按语言选择合适的简称。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.avatar(mut v, p, "user", "AC", "Ada Chen", 44.0)
dracula.label(mut v, p, "name", "Ada Chen", .Body)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
