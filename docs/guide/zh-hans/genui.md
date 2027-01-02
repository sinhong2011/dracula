# 流式渲染生成式界面

> 在同一条回复中，依次显示文字、HTML 图表和原生按钮。

打开[混合回复示例](https://sinhong2011.github.io/dracula/replies/?lang=zh-Hans#mixed)，点击“模拟流式输出”。文字会逐段出现，随后是图表和按钮。点击“比较两周”，ChatKit 卡片就会列出上周完成的 40 项任务和本周的 48 项。示例在本地运行，无需 API 密钥。

## 解析一条回复

请使用 [v0.7.0](https://github.com/sinhong2011/dracula/tree/v0.7.0)的代码。为每条消息创建一个新的 `ReplyStream`。以下示例中的 `chunks` 是客户端解析传输协议后，分批收到的 UTF-8 消息字节。

```blood
let stream = dracula.ReplyStream.new()
for chunk in chunks {
    if !stream.push(chunk) { return 1 }
}
if !stream.finish() { return 1 }
let blocks = dracula.ReplyStream.into_blocks(move stream)
```

如果直接接收 OpenAI 的原始 SSE 事件，请将上面两处 `dracula.ReplyStream` 都换成 `dracula.OpenAiStream`，并保留事件之间的空行。API 密钥只存放在服务端。

## 逐个显示区块

1. 每次 `push` 成功后，读取 `stream.blocks()` 显示新增的文字。当 `stream.pending_kind()` 返回区块类型时，先为预览留出空间。
2. 收到区块结束标记后，用 `dracula.web.Html.parse` 解析 `html`，或将解析好的 `openui` 或 `chatkit` 组件树交给 `dracula.generated` 渲染。同一张卡片沿用相同的键值，重绘时就不会重播入场动画。
3. 等 `finish()` 成功后再启用按钮。逐一确认操作和参数都在应用允许的范围内。取消时调用 `stream.cancel()`，取消或解析失败时都要清除预览。

参考[混合界面示例](https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/hybrid/main.blood)处理点击事件，或阅读[完整接入指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/genui.md)了解浏览器和桌面端的实现。也可以中途停止流式输出，[检查退场动画](https://sinhong2011.github.io/dracula/guide/zh-hans/ui-review)。
