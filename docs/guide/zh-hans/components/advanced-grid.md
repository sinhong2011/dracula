# 高级数据表格

> 搜索 1,000 个文件，编辑文件名或大小，并跨列选中单元格。左右滚动可查看文件所有者和版本。

Blood 0.0.26 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#advanced-grid) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L285)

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
| `model` | `GridModel` | 将 dracula.GridModel.new() 存入应用状态。调用 replace 传入列和逐行排列的单元格。为允许编辑的 GridColumn 设置 editable。用 paginate(25) 设置每页 25 行，或用 paginate(0) 关闭分页。 |
| `spec` | `GridSpec` | 将 content_width 设为大于 width 即可横向滚动。空间足够时，frozen 会固定画面左侧指定数量的列。开启 reorderable 可拖动列标题，开启 ranges 可选中单元格区域。filter_col 使用从 0 开始的原始列索引。 |
| `change` | `\|move GridChange\| -> Msg` | 将 GridChange 传给 dracula.update_grid。开启 ranges 后，按 Ctrl+A 或 ⌘A 可选中整页，按 Ctrl+C 或 ⌘C 会发送 .Copy(text)，由应用将以制表符分隔的数据写入剪贴板。 |

## 用法

双击文件名或大小，或按 Enter 或 F2 开始编辑。拖动列标题可移动列，拖动分隔线可调整列宽。按住 Shift 再点击单元格或按方向键可扩大选区。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
// In setup, enable editing on the File and KB columns.
// columns[0].editable = true
// columns[2].editable = true
// s.files.replace(move columns, move cells)
// s.files.paginate(25)
dracula.advanced_grid(mut v, p, "files", s.files, dracula.GridSpec {
    width, visible: 4, lang: s.lang
    content_width: std.f32.clamp(width + 156.0, 470.0, 724.0)
    frozen: 1, reorderable: true, ranges: true
    filter_col: .Some(1), filters: ["PDF", "CSV", "PNG"]
    filter_label: dracula.tr(s.lang, "All types", "所有類型", "全部类型")
}) { move event => Msg.FilesGrid(move event) }
// In update, handle Msg.FilesGrid(event).
// dracula.update_grid(mut s.files, mut cmds, move event)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
