# 标签组

> 同时选择多个标签，也能逐一取消。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#tag-group) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L156)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tag_group

```blood
pub fn tag_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: [bool], pick: |u64| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `labels` | `[str]` | 按显示顺序排列的标签简称。 |
| `selected` | `[bool]` | 每个标签的选中状态。 |
| `pick` | `\|u64\| -> Msg` | 将从 0 开始的标签索引转为消息。 |

## 用法

按标签顺序保存各自的布尔值。只切换 pick 返回的索引所对应的值。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.tag_group(mut v, p, "tags", ["Design", "Code", "Docs"],
    s.tags) { index => Msg.Tag(index) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
