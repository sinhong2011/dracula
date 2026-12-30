import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculasegmented`,text:`dracula.segmented`},{depth:2,id:`用法`,text:`用法`}],a={title:`分段控件`,description:`切换日、周、月三种范围。`,group:`控件`,order:15};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`分段控件 · Dracula`,description:`切换日、周、月三种范围。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#segmented`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L125`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculasegmented`,children:`dracula.segmented`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn segmented<Msg>(mut v: ui.View<Msg>, key: str, labels: [str], values: [i32],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    selected: i32, spec: SegmentSpec, pick: |i32| -> Msg)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父级中保持不变的标识符。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`labels`}),` (`,t(i.code,{children:`[str]`}),`) 按显示顺序排列的选项文字。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`values`}),` (`,t(i.code,{children:`[i32]`}),`) 按相同顺序为每个选项指定整数。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`selected`}),` (`,t(i.code,{children:`i32`}),`) 要突出显示的值。找不到时不选中任何项。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`SegmentSpec`}),`) 各段宽度、颜色和字体。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`pick`}),` (`,t(i.code,{children:`|i32| -> Msg`}),`) 将选中的值转换为消息。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`每个选项配一个不重复的整数。切换语言时只更新文字，保留原值。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.segmented(mut v, "range", ["Day", "Week", "Month"], [0i32, 1i32, 2i32],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    s.range, dracula.SegmentSpec { cell: 78.0, track: p.canvas, text: p.ink,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        thumb: p.accent, selected: p.on_accent }) { value => Msg.Range(value) }`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};