# Stream generated UI

> Combine text, an HTML chart and a native button in one assistant reply.

Open the [mixed reply demo](https://sinhong2011.github.io/dracula/replies/?lang=en#mixed) and select **Play stream**. Watch the text arrive, then the chart and button. Choose **Compare weeks** to see a ChatKit card with last week's 40 tasks and this week's 48. The demo runs locally without an API key.

## Decode one reply

Use the [v0.7.0 release](https://github.com/sinhong2011/dracula/tree/v0.7.0) for this example. Use a fresh `ReplyStream` for each message. Here `chunks` supplies UTF-8 byte slices of the message text after your client decodes the transport.

```blood
let stream = dracula.ReplyStream.new()
for chunk in chunks {
    if !stream.push(chunk) { return 1 }
}
if !stream.finish() { return 1 }
let blocks = dracula.ReplyStream.into_blocks(move stream)
```

If you receive raw OpenAI server-sent events, use `dracula.OpenAiStream` in both places and preserve the blank lines between events. Keep the API key on your server.

## Reveal each block

1. After each successful `push`, read `stream.blocks()` to show new text. When `stream.pending_kind()` reports an opening fence, reserve space for the preview.
2. Once the fence closes, render `html` with `dracula.web.Html.parse` or pass the parsed `openui` or `chatkit` tree to `dracula.generated`. Keep the card key stable so redraws do not replay its entrance.
3. Enable actions only after `finish()` succeeds. Check each action and payload against the operations your app allows. On cancellation call `stream.cancel()`. Clear previews on cancellation or failure.

See the [hybrid app](https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/hybrid/main.blood) for click handling and the [full integration guide](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/genui.md) for browser and desktop examples. [Test the exit animation](https://sinhong2011.github.io/dracula/guide/ui-review) by stopping a stream.
