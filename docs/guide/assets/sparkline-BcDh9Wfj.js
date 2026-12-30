import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculasparkline`,text:`dracula.sparkline`},{depth:2,id:`用法`,text:`用法`}],a={title:`趋势图`,description:`切换时间范围，比较 17 个样本的峰值。`,group:`图表`,order:37};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`趋势图 · Dracula`,description:`切换时间范围，比较 17 个样本的峰值。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#sparkline`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L37`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculasparkline`,children:`dracula.sparkline`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn sparkline<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size, samples: [u64], color: ui.Color, count: u64)`})}})}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父级中保持不变的标识符。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`size`}),` (`,t(i.code,{children:`ui.Size`}),`) 图表的宽度和高度，单位为点。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`samples`}),` (`,t(i.code,{children:`[u64]`}),`) 按绘制顺序排列的数值，以峰值决定比例。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`color`}),` (`,t(i.code,{children:`ui.Color`}),`) 折线与下方渐变使用的颜色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`count`}),` (`,t(i.code,{children:`u64`}),`) 预期样本数，请使用 2 到 65 个点。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`让 count 与样本数一致。数据不完整时只会画出水平基线。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.sparkline(mut v, "trend", ui.Size { w: 280.0, h: 96.0 },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    [12u64, 23, 17, 29, 42, 30, 38, 32, 28, 39, 51, 38, 49, 45, 64, 58, 77],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    p.accent, 17)`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};