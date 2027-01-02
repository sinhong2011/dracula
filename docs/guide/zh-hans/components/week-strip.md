# 周进度栏

> 选择日期并比较一周的进度环。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#week-strip) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/planner.blood#L138)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.week_strip

```blood
pub fn week_strip<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, selected: PlanDate, progress: [f32], pick: |DatePick| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `selected` | `PlanDate` | 当前选中的日期。 |
| `progress` | `[f32]` | 周一至周日，每日为 0 到 1。 |
| `pick` | `\|DatePick\| -> Msg` | 在 update 保存 pick.date 并调用 pick.focus(mut cmds)。 |

## 用法

切换周次后更新进度值。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.week_strip(mut v, p, "week", s.date,
    [0.9, 1.0, 0.35, 0.5, 0.2, 0.0, 0.0]) { pick => .Date(pick) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
