import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculafloatingpanel`,text:`dracula.floating_panel`},{depth:2,id:`用法`,text:`用法`}],a={title:`对话框`,description:`打开对话框，选择确认或取消。`,group:`状态反馈`,order:50};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`对话框 · Dracula`,description:`打开对话框，选择确认或取消。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#dialog`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L90`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculafloatingpanel`,children:`dracula.floating_panel`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn floating_panel<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, layer: str, key: str, box: ui.Box, spec: PanelSpec,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    move backdrop: Backdrop<Msg>, body: |mut ui.View<Msg>| -> (),`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`layer`}),` (`,t(i.code,{children:`str`}),`) 浮层和背景遮罩的标识符。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 浮层中 position 节点下的面板标识符。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`box`}),` (`,t(i.code,{children:`ui.Box`}),`) 面板的尺寸、间距和样式。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`PanelSpec`}),`) 位置、滚动、遮罩和阴影。默认居中。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`backdrop`}),` (`,t(i.code,{children:`Backdrop<Msg>`}),`) 使用 .Dialog 拦截面板后方的点击。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`body`}),` (`,t(i.code,{children:`|mut ui.View<Msg>| -> ()`}),`) 在此绘制对话框内容和操作按钮。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`在堆叠中显示对话框，打开时禁用背景控件，关闭后将焦点还给原按钮。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`let style = v.style(ui.Style { bg: .Some(p.surface), radius: 16.0 })`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.floating_panel(mut v, "layer", "panel",`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    ui.Box { style, w: .Fixed(380.0), pad: ui.Insets.all(24.0) },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.PanelSpec {}, .Dialog) { mut v =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Close(false))`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};