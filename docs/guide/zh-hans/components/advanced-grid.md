# 高级数据表格

> 搜索 1,000 个文件、编辑文件名或大小，或跨列选中单元格。切换到“详细信息”可查看自定义单元格和置顶分组标题，未排序时可用手柄拖动整行。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#advanced-grid) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/advanced_grid.blood#L353)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.advanced_grid

```blood
pub fn advanced_grid<Msg: std.Storable>(mut v: ui.View<Msg>, p: Palette, key: str, model: GridModel, spec: GridSpec, change: |move GridChange| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `model` | `GridModel` | 将 dracula.GridModel.new() 存入应用状态。调用 replace 传入列和逐行排列的单元格。为 GridColumn 指定固定 ID，使用 column_settings() 保存布局，再以 restore_columns(settings) 恢复。editable 允许编辑，fixed 锁定位置和宽度，row_header 选中整行。用 paginate(25) 设置每页 25 行，或用 paginate(0) 关闭分页。 |
| `spec` | `GridSpec` | 将 content_width 设为大于 width 即可横向滚动。空间足够时，frozen 会固定画面左侧指定数量的列。开启 reorderable 可拖动列标题，movable_rows 可在未排序时移动行，ranges 可选中单元格区域。用 set_row_heights 和 set_sections 设置行高与分组。filter_col 使用从 0 开始的原始列索引。 |
| `change` | `\|move GridChange\| -> Msg` | 将 GridChange 传给 dracula.update_grid_with，并将计时器事件传回同一表格，拖动到边缘即可连续滚动。开启 ranges 后，按 Ctrl+A 或 ⌘A 可选中整页，按 Ctrl+C 或 ⌘C 会发送 .Copy(text)，由应用将以制表符分隔的数据写入剪贴板。 |

## 用法

点击“详细信息”按月份分组。拖动复选框旁的手柄，或聚焦后按 Alt／Option 加上下键移动文件。排序时手柄会隐藏。点击“类型”，再按住 Shift 点击 KB，可在各类型内按大小排序。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
// In setup, enable editing on the File and KB columns.
// columns[0].id = "file"
// columns[0].max_width = 320.0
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
// dracula.update_grid_with(mut s.files, mut cmds, move event) { move e => Msg.FilesGrid(move e) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
