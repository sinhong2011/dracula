# 复选框

> 选择邮件更新、推送通知，或同时开启两者。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#checkbox) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/widgets.blood#L51)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.checkbox

```blood
pub fn checkbox<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str, checked: bool, move msg: Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `label` | `str` | 界面和屏幕阅读器共用的标签。 |
| `checked` | `bool` | 设为 true 时显示对勾。 |
| `msg` | `Msg` | 切换选项时发送的消息。 |

## 用法

每个选项各用一个布尔值。用户点击方框或文字时，在 update 中切换对应的值。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
v.col("alerts", ui.Box { gap: 4.0 }) { mut v =>
    dracula.checkbox(mut v, p, "email", "Email updates", s.email, Msg.Email)
    dracula.checkbox(mut v, p, "push", "Push notifications", s.push, Msg.Push)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
