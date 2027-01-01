# 菜单

> 试着在菜单中切换语言。这里只会改变示例中的选项，文档语言保持不变。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#menu) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/menu.blood#L47)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.menu

```blood
pub fn menu<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], state: MenuState,
    spec: MenuSpec, send: |MenuChange| -> Msg,
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 按显示顺序排列的选项。翻译时请保留原顺序。 |
| `state` | `MenuState` | 记录选中项的索引和菜单打开状态。 |
| `spec` | `MenuSpec` | 位置和宽度，单位为点。触发按钮默认水平居中。 |
| `send` | `\|MenuChange\| -> Msg` | 将每次 MenuChange 转为应用消息。 |

## 用法

在模型中存储 dracula.MenuState，收到 Msg.Menu(change) 时调用 dracula.update_menu(mut app.state.menu, mut cmds, change)。使用上下键移动、Enter 选择、Esc 取消。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
v.stack("picker", ui.Box.fixed(220.0, 166.0)) { mut v =>
    dracula.menu(mut v, p, "language", ["English", "繁體中文", "简体中文"],
        s.menu, dracula.MenuSpec {}) { change => Msg.Menu(change) }
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
