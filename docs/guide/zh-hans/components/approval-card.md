# 审批卡

> 查看逐行差异，决定是否允许修改。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#approval-card) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L160)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.6.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.approval_card

```blood
pub fn approval_card<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, title: str, file: str,
    lines: [DiffLine], decide: |Approval| -> Msg)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 通过 a.theme().palette(lang) 获取调色板。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `title` | `str` | 审批提示。 |
| `file` | `str` | 显示的路径。 |
| `lines` | `[DiffLine]` | 上下文、新增和删除的行。 |
| `decide` | `\|Approval\| -> Msg` | 将 .Reject 或 .AllowOnce 转为消息。 |

## 用法

预览仅记录决定。应用前请在应用中验证待处理的更改。

在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。

```blood
dracula.approval_card(mut v, p, "edit", "Apply this edit?", "src/theme.ts", [
    dracula.DiffLine { kind: .Removed, number: 9, text: "radius = 8" },
    dracula.DiffLine { kind: .Added, number: 9, text: "radius = 12" }
]) { answer => .Decide(answer) }
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
