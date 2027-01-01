# 加载指示器

> 暂停或继续模拟同步。开启减少动态效果时，指示器会保持静止，文字仍会显示同步状态。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#spinner) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/loading.blood#L29)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.spinner

```blood
pub fn spinner<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `label` | `str` | 说明当前任务的文字。若旁边已有说明，可传入空字符串。 |

## 用法

用简短的文字说明进行中的任务。在 update 中切换 s.paused，暂停时移除加载指示器。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
if s.paused {
    dracula.label(mut v, p, "paused", "Sync paused", .Muted)
} else {
    dracula.spinner(mut v, p, "sync", "Syncing files")
}
dracula.action(mut v, p, "toggle", if s.paused { "Resume" } else { "Pause" },
    .Plain, Msg.ToggleSync)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
