# 搜索框

> 输入文字筛选文件。按 Enter 选择第一条结果，按 Esc 清空搜索框。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#search-field) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L106)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.search_field

```blood
pub fn search_field<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField, lang: Locale,
    move submit: Msg, clear: |ui.Id| -> Msg, edit: |move ui.FieldChange| -> Msg,
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `hint` | `str` | 占位文字和无障碍名称。 |
| `model` | `ui.TextField` | 搜索文本、选区和输入法组字状态。 |
| `lang` | `Locale` | 清除按钮的语言。 |
| `submit` | `Msg` | 完成组字后按 Enter 发送的消息。 |
| `clear` | `\|ui.Id\| -> Msg` | 将输入框的焦点标识符封装为清除消息。 |
| `edit` | `\|move ui.FieldChange\| -> Msg` | 将每次文本更改转为消息。 |

## 用法

用 s.query.apply_change 应用编辑。清除时调用 s.query.set("") 和 cmds.focus(id)。由应用决定如何筛选及提交结果。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
dracula.search_field(mut v, p, "search", "Search files", s.query, s.lang,
    Msg.Find, { id => Msg.ClearSearch(id) }) { move edit =>
    Msg.SearchEdit(move edit)
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
