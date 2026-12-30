import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculamirroredbars`,text:`dracula.mirrored_bars`},{depth:2,id:`用法`,text:`用法`}],a={title:`双向柱状图`,description:`沿着同一条中轴比较传入与传出流量。`,group:`图表`,order:38};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`双向柱状图 · Dracula`,description:`沿着同一条中轴比较传入与传出流量。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#bars`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L73`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculamirroredbars`,children:`dracula.mirrored_bars`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn mirrored_bars<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    upper: [u64], lower: [u64], colors: BarColors, count: u64, active: bool = true)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父级中保持不变的标识符。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`size`}),` (`,t(i.code,{children:`ui.Size`}),`) 图表的宽度和高度，单位为点。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`upper`}),` (`,t(i.code,{children:`[u64]`}),`) 从中轴向上延伸的数值。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`lower`}),` (`,t(i.code,{children:`[u64]`}),`) 从中轴向下延伸的数值。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`colors`}),` (`,t(i.code,{children:`BarColors`}),`) 两组柱子、底轨和中轴的颜色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`count`}),` (`,t(i.code,{children:`u64`}),`) 每组数据的预期长度。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`active`}),` (`,t(i.code,{children:`bool`}),`) 默认为 true。设为 false 时只显示网格。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`按索引配对上下两组数据。两者共用峰值，数值相同的柱子会等长。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.mirrored_bars(mut v, "traffic", ui.Size { w: 280.0, h: 96.0 },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    [24u64, 14, 38, 28, 26, 16, 12, 22, 28, 37, 30, 22, 17, 15, 8, 12, 14, 10,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        7, 11, 16, 28, 22, 29, 37, 32, 30, 45, 48, 37, 40, 28, 31, 21, 19, 10],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    [12u64, 16, 25, 18, 31, 15, 19, 25, 21, 30, 14, 11, 9, 17, 28, 19, 15, 12,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        18, 13, 20, 17, 11, 32, 24, 23, 17, 19, 12, 16, 29, 32, 25, 18, 12, 8],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.BarColors { upper: p.accent, lower: p.warning,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        track: p.canvas, axis: p.surface }, 36)`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};