import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`draculafield`,text:`dracula.field`},{depth:2,id:`用法`,text:`用法`}],a={title:`输入框`,description:`输入消息后按 Enter 提交。`,group:`控件`,order:17};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`输入框 · Dracula`,description:`输入消息后按 Enter 提交。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#field`,children:`交互示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L154`,children:`源代码`})]}}),`
`,t(i.p,{get children(){return[`通过 `,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`CLI`}),` 运行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`添加 Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`draculafield`,children:`dracula.field`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn field<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    move submit: Msg, edit: |move ui.FieldChange| -> Msg,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 传入 draw 的当前视图。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`p`}),` (`,t(i.code,{children:`Palette`}),`) 由 dracula.palette(app.dark) 获取的主题色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 输入框本身的标识符，可用于请求焦点。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`hint`}),` (`,t(i.code,{children:`str`}),`) 输入框为空时显示的提示文字。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`model`}),` (`,t(i.code,{children:`ui.TextField`}),`) 文本、选区和输入法组字状态。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`submit`}),` (`,t(i.code,{children:`Msg`}),`) 完成组字后按 Enter 发送的消息。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`edit`}),` (`,t(i.code,{children:`|move ui.FieldChange| -> Msg`}),`) 将每次编辑包装成应用消息。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`用 s.draft.apply_change 应用编辑。若另设提交按钮，先确认 marked_line 为空，避免中断输入法组字。`}),`
`,t(i.p,{get children(){return[`这段 `,t(i.code,{children:`draw`}),` 示例用 `,t(i.code,{children:`v`}),` 表示视图，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 获取调色板，`,t(i.code,{children:`s`}),` 表示模型。请根据应用调整 `,t(i.code,{children:`Msg`}),`，并在 `,t(i.code,{children:`update`}),` 中处理消息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.field(mut v, p, "text", "Type a message", s.draft, Msg.Submit) { move change =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    Msg.Edit(move change)`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版示例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 示例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hans.txt`,children:`全部组件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};