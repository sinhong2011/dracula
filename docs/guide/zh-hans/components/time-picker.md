# 时间选择器

> 分别调整每日提醒的小时和分钟。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#time-picker) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L91)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.time_picker

```blood
pub fn time_picker<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, minutes: u64, lang: Locale, pick: |u64| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `minutes` | `u64` | 从午夜起算的分钟数，以 24 小时循环。 |
| `lang` | `Locale` | 四个按钮名称的语言。 |
| `pick` | `\|u64\| -> Msg` | 将新时间的分钟数转为消息。 |

## 用法

用 s.minutes 记录自午夜起算的分钟数。上午 9:30 对应 570，收到 Msg.Time 时保存新值。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.time_picker(mut v, p, "time", s.minutes, s.lang) { minutes =>
    Msg.Time(minutes)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
