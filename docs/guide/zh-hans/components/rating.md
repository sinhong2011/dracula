# 评分

> 点击星星或使用方向键评分。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#rating) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L74)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.rating

```blood
pub fn rating<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, value: u64, lang: Locale, pick: |RadioPick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `value` | `u64` | 填充的星星数量，范围为 0 到 5。 |
| `lang` | `Locale` | 供屏幕阅读器朗读的星级标签语言。 |
| `pick` | `\|RadioPick\| -> Msg` | 索引代表 1 到 5 的分数，标识符指向要聚焦的星星。 |

## 用法

用 0 表示尚未评分。在 update 中将 choice.index 保存为分数，再调用 choice.focus(mut cmds) 移动焦点。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.rating(mut v, p, "stars", s.stars, s.lang) { choice =>
    Msg.Stars(choice)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
