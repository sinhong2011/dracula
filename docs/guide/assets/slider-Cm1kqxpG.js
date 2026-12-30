import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculapercentslider`,text:`dracula.percent_slider`},{depth:2,id:`用法`,text:`用法`}],a={title:`滑块`,description:`拖动滑块或用方向键调整百分比。`,group:`控件`,order:16};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`滑块 · Dracula`,description:`拖动滑块或用方向键调整百分比。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#slider`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L44`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculapercentslider`,children:`dracula.percent_slider`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn percent_slider<Msg>(mut v: ui.View<Msg>, key: str, label: str, value: i32,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    live: bool, spec: PercentSpec, change: |PercentChange| -> Msg)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父级中保持不变的标识符。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`label`}),` (`,t(i.code,{children:`str`}),`) 供辅助技术读取的滑块名称。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`value`}),` (`,t(i.code,{children:`i32`}),`) 整数百分比，限制在 0 到 100 之间。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`live`}),` (`,t(i.code,{children:`bool`}),`) 拖动时为 true，松开或取消时设为 false。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`PercentSpec`}),`) 宽度、颜色，以及可选的刻度与滚轮输入。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`change`}),` (`,t(i.code,{children:`|PercentChange| -> Msg`}),`) 将 .Set、.Drag 或 .Wheel 转换为消息。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`保存 .Drag 的两个字段。下次绘制时传回 live，让滑块在拖动时紧跟指针。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.percent_slider(mut v, "level", "Slider", s.level, s.live,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.PercentSpec { width: 220.0, track: p.line, fill: p.accent }) { change =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    Msg.Slide(change)`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};