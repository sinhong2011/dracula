# 输入框

> 输入消息后按 Enter 提交。

Blood 0.0.26 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#field) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L158)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.field

```blood
pub fn field<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField,
    move submit: Msg, edit: |move ui.FieldChange| -> Msg,
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 输入框本身的标识符，可用于请求焦点。 |
| `hint` | `str` | 输入框为空时显示的提示文字。 |
| `model` | `ui.TextField` | 文本、选区和输入法组字状态。 |
| `submit` | `Msg` | 完成组字后按 Enter 发送的消息。 |
| `edit` | `\|move ui.FieldChange\| -> Msg` | 将每次编辑包装成应用消息。 |

## 用法

用 s.draft.apply_change 应用编辑。若另设提交按钮，先确认 marked_line 为空，避免中断输入法组字。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.field(mut v, p, "text", "Type a message", s.draft, Msg.Submit) { move change =>
    Msg.Edit(move change)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
