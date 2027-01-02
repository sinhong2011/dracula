# 串流呈現生成式介面

> 在同一則回覆中，依序顯示文字、HTML 圖表和原生按鈕。

開啟[混合回覆範例](https://sinhong2011.github.io/dracula/replies/?lang=zh-Hant#mixed)，按下「模擬串流」。文字會逐段出現，接著是圖表和按鈕。按下「比較兩週」，ChatKit 卡片就會列出上週完成的 40 項任務和這週的 48 項。範例在本機執行，無須 API 金鑰。

## 解析一則回覆

請使用 [v0.7.0](https://github.com/sinhong2011/dracula/tree/v0.7.0)的程式碼。每則訊息都建立一個新的 `ReplyStream`。以下範例的 `chunks` 是用戶端解開傳輸格式後，分批收到的 UTF-8 訊息位元組。

```blood
let stream = dracula.ReplyStream.new()
for chunk in chunks {
    if !stream.push(chunk) { return 1 }
}
if !stream.finish() { return 1 }
let blocks = dracula.ReplyStream.into_blocks(move stream)
```

若直接接收 OpenAI 的原始 SSE 事件，請將上面兩處 `dracula.ReplyStream` 都換成 `dracula.OpenAiStream`，並保留事件之間的空白行。API 金鑰只存放在伺服器端。

## 逐一顯示區塊

1. 每次 `push` 成功後，讀取 `stream.blocks()` 來顯示新增的文字。當 `stream.pending_kind()` 回報區塊類型時，先預留預覽空間。
2. 收到區塊結尾標記後，用 `dracula.web.Html.parse` 解析 `html`，或把已解析的 `openui` 或 `chatkit` 元件樹交給 `dracula.generated` 繪製。同一張卡片沿用相同的鍵值，重繪時就不會重播進場動畫。
3. 等 `finish()` 成功後才啟用按鈕。逐一確認動作和參數都在應用程式允許的範圍內。取消時呼叫 `stream.cancel()`，取消或解析失敗時都要清除預覽。

參考[混合介面範例](https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/hybrid/main.blood)處理按鈕事件，或閱讀[完整接入指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/genui.md)了解瀏覽器和桌面端的實作。也可以中途停止串流，[檢查退場動畫](https://sinhong2011.github.io/dracula/guide/zh-hant/ui-review)。
