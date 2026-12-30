import{pn as e,tn as t}from"./quartzdocs-CYk77kmO.js";import{n,t as r}from"./mdx-head-D6OcuZ9i.js";var i=[{depth:2,id:`draculafield`,text:`dracula.field`},{depth:2,id:`usage`,text:`Usage`}],a={title:`Text field`,description:`Type a message and press Enter to submit it.`,group:`Controls`,order:17};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`Text field · Dracula`,description:`Type a message and press Enter to submit it.`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=en#field`,children:`Interactive example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L154`,children:`Source`})]}}),`
`,t(i.p,{get children(){return[`Run `,t(i.code,{children:`dracula gallery`}),` with the `,t(i.a,{href:`/dracula/guide/installation`,children:`CLI`}),` or `,t(i.a,{href:`/dracula/guide/package`,children:`add the Git dependency`}),`.`]}}),`
`,t(i.h2,{id:`draculafield`,children:`dracula.field`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn field<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    move submit: Msg, edit: |move ui.FieldChange| -> Msg,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) Current view passed to draw.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`p`}),` (`,t(i.code,{children:`Palette`}),`) Theme colors from dracula.palette(app.dark).`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) ID of the input itself. Use it to request focus.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`hint`}),` (`,t(i.code,{children:`str`}),`) Placeholder shown when the field is empty.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`model`}),` (`,t(i.code,{children:`ui.TextField`}),`) Text, selection and IME composition state.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`submit`}),` (`,t(i.code,{children:`Msg`}),`) Message for Enter after composition finishes.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`edit`}),` (`,t(i.code,{children:`|move ui.FieldChange| -> Msg`}),`) Wraps each edit in an app message.`]}}),`
`]}}),`
`,t(i.h2,{id:`usage`,children:`Usage`}),`
`,t(i.p,{children:`Apply edits with s.draft.apply_change. If you add a submit button, check that marked_line is empty before sending.`}),`
`,t(i.p,{get children(){return[`This is a `,t(i.code,{children:`draw`}),` excerpt. Use `,t(i.code,{children:`v`}),` for the view, `,t(i.code,{children:`p = dracula.palette(app.dark)`}),` for colors and `,t(i.code,{children:`s`}),` for the gallery model. Adapt the `,t(i.code,{children:`Msg`}),` variants and handle them in `,t(i.code,{children:`update`}),`.`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.field(mut v, p, "text", "Type a message", s.draft, Msg.Submit) { move change =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    Msg.Edit(move change)`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`Desktop example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM example`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.txt`,children:`All components`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};