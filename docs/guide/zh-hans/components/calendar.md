# 月历

> 切换月份并比较每日工作量。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#calendar) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner.blood#L190)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.calendar

```blood
pub fn calendar<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, selected: PlanDate, levels: [f32], pick: |DatePick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `selected` | `PlanDate` | 当前选中的日期。 |
| `levels` | `[f32]` | 从每月一日开始的工作量，范围 0 到 1。 |
| `pick` | `\|DatePick\| -> Msg` | 在 update 保存 pick.date 并调用 pick.focus(mut cmds)。 |

## 用法

较矮的面板可改用参数相同的 dracula.calendar_compact。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.calendar(mut v, p, "month", s.date, [0.2, 0.8, 0.4]) { pick => .Date(pick) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
