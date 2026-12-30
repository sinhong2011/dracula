import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`解析一則回覆`,text:`解析一則回覆`},{depth:2,id:`逐一顯示區塊`,text:`逐一顯示區塊`}],a={group:`使用指南`,title:`串流呈現生成式介面`,description:`在同一則回覆中，依序顯示文字、HTML 圖表和原生按鈕。`,order:6};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,ol:`ol`,p:`p`,pre:`pre`,span:`span`,...n(),...e.components};return[t(r,{title:`串流呈現生成式介面 · Dracula`,description:`在同一則回覆中，依序顯示文字、HTML 圖表和原生按鈕。`}),`
`,t(i.p,{get children(){return[`開啟`,t(i.a,{href:`https://sinhong2011.github.io/dracula/replies/?lang=zh-Hant#mixed`,children:`混合回覆範例`}),`，按下「模擬串流」。文字會逐段出現，接著是圖表和按鈕。按下「比較兩週」，ChatKit 卡片就會列出上週完成的 40 項任務和這週的 48 項。範例在本機執行，無須 API 金鑰。`]}}),`
`,t(i.h2,{id:`解析一則回覆`,children:`解析一則回覆`}),`
`,t(i.p,{get children(){return[`請使用 `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main`,children:`main 分支`}),`的程式碼。每則訊息都建立一個新的 `,t(i.code,{children:`ReplyStream`}),`。以下範例的 `,t(i.code,{children:`chunks`}),` 是用戶端解開傳輸格式後，分批收到的 UTF-8 訊息位元組。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`let stream = dracula.ReplyStream.new()`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`for chunk in chunks {`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    if !stream.push(chunk) { return 1 }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`if !stream.finish() { return 1 }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`let blocks = dracula.ReplyStream.into_blocks(move stream)`})}})]}})}}),`
`,t(i.p,{get children(){return[`若直接接收 OpenAI 的原始 SSE 事件，請將上面兩處 `,t(i.code,{children:`dracula.ReplyStream`}),` 都換成 `,t(i.code,{children:`dracula.OpenAiStream`}),`，並保留事件之間的空白行。API 金鑰只存放在伺服器端。`]}}),`
`,t(i.h2,{id:`逐一顯示區塊`,children:`逐一顯示區塊`}),`
`,t(i.ol,{get children(){return[`
`,t(i.li,{get children(){return[`每次 `,t(i.code,{children:`push`}),` 成功後，讀取 `,t(i.code,{children:`stream.blocks()`}),` 來顯示新增的文字。當 `,t(i.code,{children:`stream.pending_kind()`}),` 回報區塊類型時，先預留預覽空間。`]}}),`
`,t(i.li,{get children(){return[`收到區塊結尾標記後，用 `,t(i.code,{children:`dracula.web.Html.parse`}),` 解析 `,t(i.code,{children:`html`}),`，或把已解析的 `,t(i.code,{children:`openui`}),` 或 `,t(i.code,{children:`chatkit`}),` 元件樹交給 `,t(i.code,{children:`dracula.generated`}),` 繪製。同一張卡片沿用相同的鍵值，重繪時就不會重播進場動畫。`]}}),`
`,t(i.li,{get children(){return[`等 `,t(i.code,{children:`finish()`}),` 成功後才啟用按鈕。逐一確認動作和參數都在應用程式允許的範圍內。取消時呼叫 `,t(i.code,{children:`stream.cancel()`}),`，取消或解析失敗時都要清除預覽。`]}}),`
`]}}),`
`,t(i.p,{get children(){return[`參考`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/hybrid/main.blood`,children:`混合介面範例`}),`處理按鈕事件，或閱讀`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/docs/genui.md`,children:`完整接入指南`}),`了解瀏覽器和桌面端的實作。也可以中途停止串流，`,t(i.a,{href:`/dracula/guide/zh-hant/ui-review`,children:`檢查退場動畫`}),`。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};