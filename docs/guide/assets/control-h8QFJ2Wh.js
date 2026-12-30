import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculaanimated`,text:`dracula.animated`},{depth:2,id:`用法`,text:`用法`}],a={title:`控件`,description:`切换同一控件的颜色与圆角半径。`,group:`动效`,order:57};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`控件 · Dracula`,description:`切换同一控件的颜色与圆角半径。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#control`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/motion.blood#L31`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculaanimated`,children:`dracula.animated`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn animated<Msg>(mut v: ui.View<Msg>, effect: Effect, base: ui.Style = ui.Style {}, immediate_input: bool = false) -> ui.StyleId`})}})}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`effect`}),` (`,t(i.code,{children:`Effect`}),`) .Control 使用 180 毫秒的弹簧动画切换样式，入场时没有位移。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`base`}),` (`,t(i.code,{children:`ui.Style`}),`) 用 bg 和 radius 指定目标颜色和圆角半径。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`immediate_input`}),` (`,t(i.code,{children:`bool`}),`) 此预设本身就会跳过入场淡入。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`更改样式时保留相同的标识符。若换成新控件，就无法从原来的形状和颜色开始过渡。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`let ink = if s.rounded { p.success } else { p.accent }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`let style = dracula.animated(mut v, .Control, ui.Style {`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    bg: .Some(ink), radius: if s.rounded { 26.0 } else { 10.0 }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`})`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`v.rect("control", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};