# 横幅

> 关闭更新公告，再次显示横幅。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#banner) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L164)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.banner

```blood
pub fn banner<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, text: str, tone: NoticeTone, lang: Locale, move close: Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `text` | `str` | 公告内容。 |
| `tone` | `NoticeTone` | 用 NoticeTone 指定图标和颜色。 |
| `lang` | `Locale` | 关闭按钮的语言。 |
| `close` | `Msg` | 关闭横幅时发送的消息。 |

## 用法

用 s.banner 控制显示状态。关闭时设为 false，有新版本时再显示。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
if s.banner {
    dracula.banner(mut v, p, "updates", "Updates available", .Info, s.lang, Msg.Banner)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
