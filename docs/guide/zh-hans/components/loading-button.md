# 加载按钮

> 试试模拟下载。只有选中的文件会显示进度，其他按钮留在原位，等下载完成后即可使用。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#loading-button) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/loading.blood#L43)

## 安装方式

此示例需要使用[源码包](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)，v0.5.0 下载版尚未收录。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.loading_button

```blood
pub fn loading_button<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, text: str, working: str,
    state: LoadingState, tone: ActionTone, move msg: Msg, context: str = "",
)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | 传入 draw 的当前视图。 |
| `p` | `Palette` | 由 dracula.palette(app.dark) 获取的主题色。 |
| `key` | `str` | 在父级中保持不变的标识符。 |
| `text` | `str` | 可用或禁用时显示的文字。 |
| `working` | `str` | 加载指示器旁的文字。按钮会预留两种状态所需的宽度。 |
| `state` | `LoadingState` | 用 .Ready 接受操作、.Busy 标记正在执行的任务、.Disabled 禁用需等待的操作。 |
| `tone` | `ActionTone` | 可选 .Primary、.Plain、.Quiet 或 .Danger。 |
| `msg` | `Msg` | 按钮可用时，按下后发送此消息以开始任务。 |
| `context` | `str` | 可选。附加在无障碍名称后的文字，例如用文件名区分多个下载按钮。 |

## 用法

将下载中的文件 ID 传给 dracula.loading_state。在 update 中，仅在空闲时将 s.downloading 设为 .Some(id)，成功、失败或取消时清空。若列表会重新排序，请使用固定 ID。

这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。

```blood
let files = ["Notes.pdf", "Photos.zip", "Budget.csv"]
for id in 0u64..files.len() {
    v.row_ix(id, ui.Box { align: .Center }) { mut v =>
        dracula.paragraph(mut v, p, "name", files[id], .Body)
        let state = dracula.loading_state(s.downloading, id)
        dracula.loading_button(mut v, p, "download", "Download", "Downloading",
            state, .Primary, Msg.Download(id), files[id])
    }
}
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
