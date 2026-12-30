import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`解析一条回复`,text:`解析一条回复`},{depth:2,id:`逐个显示区块`,text:`逐个显示区块`}],a={group:`使用指南`,title:`流式渲染生成式界面`,description:`在同一条回复中，依次显示文字、HTML 图表和原生按钮。`,order:6};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,ol:`ol`,p:`p`,pre:`pre`,span:`span`,...n(),...e.components};return[t(r,{title:`流式渲染生成式界面 · Dracula`,description:`在同一条回复中，依次显示文字、HTML 图表和原生按钮。`}),`
`,t(i.p,{get children(){return[`打开`,t(i.a,{href:`https://sinhong2011.github.io/dracula/replies/?lang=zh-Hans#mixed`,children:`混合回复示例`}),`，点击“模拟流式输出”。文字会逐段出现，随后是图表和按钮。点击“比较两周”，ChatKit 卡片就会列出上周完成的 40 项任务和本周的 48 项。示例在本地运行，无需 API 密钥。`]}}),`
`,t(i.h2,{id:`解析一条回复`,children:`解析一条回复`}),`
`,t(i.p,{get children(){return[`请使用 `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main`,children:`main 分支`}),`的代码。为每条消息创建一个新的 `,t(i.code,{children:`ReplyStream`}),`。以下示例中的 `,t(i.code,{children:`chunks`}),` 是客户端解析传输协议后，分批收到的 UTF-8 消息字节。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`let stream = dracula.ReplyStream.new()`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`for chunk in chunks {`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    if !stream.push(chunk) { return 1 }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`if !stream.finish() { return 1 }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`let blocks = dracula.ReplyStream.into_blocks(move stream)`})}})]}})}}),`
`,t(i.p,{get children(){return[`如果直接接收 OpenAI 的原始 SSE 事件，请将上面两处 `,t(i.code,{children:`dracula.ReplyStream`}),` 都换成 `,t(i.code,{children:`dracula.OpenAiStream`}),`，并保留事件之间的空行。API 密钥只存放在服务端。`]}}),`
`,t(i.h2,{id:`逐个显示区块`,children:`逐个显示区块`}),`
`,t(i.ol,{get children(){return[`
`,t(i.li,{get children(){return[`每次 `,t(i.code,{children:`push`}),` 成功后，读取 `,t(i.code,{children:`stream.blocks()`}),` 显示新增的文字。当 `,t(i.code,{children:`stream.pending_kind()`}),` 返回区块类型时，先为预览留出空间。`]}}),`
`,t(i.li,{get children(){return[`收到区块结束标记后，用 `,t(i.code,{children:`dracula.web.Html.parse`}),` 解析 `,t(i.code,{children:`html`}),`，或将解析好的 `,t(i.code,{children:`openui`}),` 或 `,t(i.code,{children:`chatkit`}),` 组件树交给 `,t(i.code,{children:`dracula.generated`}),` 渲染。同一张卡片沿用相同的键值，重绘时就不会重播入场动画。`]}}),`
`,t(i.li,{get children(){return[`等 `,t(i.code,{children:`finish()`}),` 成功后再启用按钮。逐一确认操作和参数都在应用允许的范围内。取消时调用 `,t(i.code,{children:`stream.cancel()`}),`，取消或解析失败时都要清除预览。`]}}),`
`]}}),`
`,t(i.p,{get children(){return[`参考`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/hybrid/main.blood`,children:`混合界面示例`}),`处理点击事件，或阅读`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/docs/genui.md`,children:`完整接入指南`}),`了解浏览器和桌面端的实现。也可以中途停止流式输出，`,t(i.a,{href:`/dracula/guide/zh-hans/ui-review`,children:`检查退场动画`}),`。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};