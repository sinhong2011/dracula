# 数据表格

> 点击列标题或在标题上按 Enter 排序，使用方向键在单元格间移动。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#data-grid) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/grid.blood#L259)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.data_grid

```blood
pub fn data_grid<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, columns: [GridColumn], cells: [str],
    state: GridState, pick: |GridPick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `columns` | `[GridColumn]` | 为每个 GridColumn 设置 label。将 numeric 设为 true 可右对齐并按数值排序，将 sortable 设为 false 可禁用排序。 |
| `cells` | `[str]` | 按行将数据放入同一份列表，最后一行缺少的单元格会留空。 |
| `state` | `GridState` | GridState 记录当前列和排序方式。排序后 selected 仍为原始数据的行索引，从 0 开始。 |
| `pick` | `\|GridPick\| -> Msg` | 将 GridPick 转为消息，处理排序、选择和键盘导航。 |

## 用法

用 dracula.GridState {} 初始化。在 update 中将 pick.state 存入 s.grid，再调用 pick.focus(mut cmds)。只读表格可用 dracula.table。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
let columns = [
    dracula.GridColumn { label: "Name" },
    dracula.GridColumn { label: "Team" },
    dracula.GridColumn { label: "Tasks", numeric: true }
]
let cells = ["Ada", "Design", "12", "Ben", "Docs", "3",
             "Dan", "Web", "24", "Chloe", "Design", "8"]
dracula.data_grid(mut v, p, "tasks", columns, cells, s.grid) { pick => Msg.Grid(pick) }
// Read-only: dracula.table(mut v, p, "tasks", columns, cells)
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
