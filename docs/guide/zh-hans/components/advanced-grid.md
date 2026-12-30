# 高级数据表格

> 表格只绘制可见的行。用方向键在单元格之间移动，按 Page Up 或 Page Down 滚动一屏，按空格键选择文件。

Blood 0.0.26 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#advanced-grid) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L200)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
pwsh -NoProfile -File ./dracula.ps1 gallery
```

## dracula.advanced_grid

```blood
pub fn advanced_grid<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, model: GridModel, spec: GridSpec, change: |move GridChange| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `model` | `GridModel` | 用 dracula.GridModel.new() 初始化。数据变化时调用 replace，传入列和逐行排列的单元格。用 paginate(25) 设置每页 25 行，或用 paginate(0) 关闭分页。 |
| `spec` | `GridSpec` | 在 GridSpec 设置表格宽度、可见行数和语言。将从 0 开始的列索引 filter_col 与 filters 配合使用，按该列的值精确筛选。 |
| `change` | `\|move GridChange\| -> Msg` | 将 GridChange 转为消息，并将事件传给 dracula.update_grid 以更新模型和键盘焦点。 |

## 用法

在 s.files 中保存 dracula.GridModel，并将 width 设为可用宽度。可搜索和筛选全部 1,000 个文件、跨页选择多行，或拖动列分隔线调整列宽。文件大小以 KB 为单位。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
// Once in setup, load row-major data and choose a page size.
// s.files.replace(move columns, move cells)
// s.files.paginate(25)
dracula.advanced_grid(mut v, p, "files", s.files, dracula.GridSpec {
    width, visible: 4, lang: s.lang, filter_col: .Some(1)
    filters: ["PDF", "CSV", "PNG"], filter_label: "All types"
}) { move event => Msg.FilesGrid(move event) }
// In update, forward the GridChange for Msg.FilesGrid(event).
// dracula.update_grid(mut s.files, mut cmds, move event)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
