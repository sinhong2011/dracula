# 短时通知

> 显示保存确认通知，2.4 秒后自动清除。

Blood 0.0.30 · [交互示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#toast) · [源代码](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/app.blood#L42)

## 安装方式

通过 [CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 运行 `dracula gallery`，或[添加 Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## dracula.App.flash

```blood
pub fn App.flash<S>(mut app: App<S>, text: str, error: bool = false, ms: u64 = 2400)
```

| 参数 | 类型 | 说明 |
| --- | --- | --- |
| `app` | `App<S>` | 存储这条消息的应用实例。 |
| `text` | `str` | 要显示的消息。传入空字符串即可清除。 |
| `error` | `bool` | 设为 true 可将消息标为错误。 |
| `ms` | `u64` | 显示时间默认为 2400 毫秒。设为零会持续显示。 |

## 用法

在 update 中调用 app.flash，在 draw 中用 dracula.notice 显示 app.message。新通知会替换上一条。

在 `update` 中通过可变的 app 调用此方法。

```blood
app.flash("Your changes are saved")
```

[桌面版示例](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM 示例](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [全部组件](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)
