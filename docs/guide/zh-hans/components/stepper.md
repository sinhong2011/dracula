# 步进器

> 将数量调整为 1 到 9，达到上下限时对应的按钮会禁用。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#stepper) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L22)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.stepper

```blood
pub fn stepper<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, value: i32, min: i32, max: i32,
    lang: Locale, change: |i32| -> Msg,
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `value` | `i32` | 当前的整数值。 |
| `min` | `i32` | 允许的最小值。 |
| `max` | `i32` | 允许的最大值。 |
| `lang` | `Locale` | 减少和增加按钮的语言。 |
| `change` | `\|i32\| -> Msg` | 将新数值转为消息。 |

## 用法

步进器会计算下一个数值。直接将 change 返回的数字存入模型即可。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.stepper(mut v, p, "quantity", s.quantity, 1, 9, s.lang) { value =>
    Msg.Quantity(value)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
