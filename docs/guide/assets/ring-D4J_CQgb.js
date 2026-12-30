import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculaprogressring`,text:`dracula.progress_ring`},{depth:2,id:`用法`,text:`用法`}],a={title:`进度环`,description:`按 +10 让圆弧顺时针延伸，按 −10 缩短圆弧。`,group:`图表`,order:39};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`进度环 · Dracula`,description:`按 +10 让圆弧顺时针延伸，按 −10 缩短圆弧。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#ring`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L4`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculaprogressring`,children:`dracula.progress_ring`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn progress_ring<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, key: str, size: ui.Size, track: ui.Color, ink: ui.Color,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    value: f32, total: f32 = 1.0, width: f32 = 3.0, live: bool = false,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父级中保持不变的标识符。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`size`}),` (`,t(i.code,{children:`ui.Size`}),`) 画布尺寸，单位为点。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`track`}),` (`,t(i.code,{children:`ui.Color`}),`) 未填充部分的颜色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`ink`}),` (`,t(i.code,{children:`ui.Color`}),`) 已完成部分的颜色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`value`}),` (`,t(i.code,{children:`f32`}),`) 完成量，单位与 total 相同。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`total`}),` (`,t(i.code,{children:`f32`}),`) 总量默认为 1.0。使用百分比时传入 100.0。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`width`}),` (`,t(i.code,{children:`f32`}),`) 线宽默认为 3.0 点。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`live`}),` (`,t(i.code,{children:`bool`}),`) 在 main 分支上，拖动期间或数值已有动画时传入 true。默认为 false。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`使用正方形画布可让四边留白一致。进度环会适应短边缩放，从顶端开始绘制。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.progress_ring(mut v, "ring", ui.Size { w: 80.0, h: 80.0 },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    p.line, p.accent, s.level.to_f32(), 100.0, 6.0)`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};