import{pn as e,tn as t}from"./quartzdocs-CYk77kmO.js";import{n,t as r}from"./mdx-head-D6OcuZ9i.js";var i=[{depth:2,id:`draculafloatingpanel`,text:`dracula.floating_panel`},{depth:2,id:`usage`,text:`Usage`}],a={title:`Dialog`,description:`Open the dialog and confirm or cancel the action.`,group:`Feedback`,order:50};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`Dialog · Dracula`,description:`Open the dialog and confirm or cancel the action.`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=en#dialog`,children:`Interactive example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L90`,children:`Source`})]}}),`
`,t(i.p,{get children(){return[`Run `,t(i.code,{children:`dracula gallery`}),` with the `,t(i.a,{href:`/dracula/guide/installation`,children:`CLI`}),` or `,t(i.a,{href:`/dracula/guide/package`,children:`add the Git dependency`}),`.`]}}),`
`,t(i.h2,{id:`draculafloatingpanel`,children:`dracula.floating_panel`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn floating_panel<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, layer: str, key: str, box: ui.Box, spec: PanelSpec,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    move backdrop: Backdrop<Msg>, body: |mut ui.View<Msg>| -> (),`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) Current view passed to draw.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`layer`}),` (`,t(i.code,{children:`str`}),`) Key for the overlay and its backdrop.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) Panel ID under the layer’s position node.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`box`}),` (`,t(i.code,{children:`ui.Box`}),`) Panel dimensions, spacing and style.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`PanelSpec`}),`) Position, scrolling, scrim and shadow. Centers by default.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`backdrop`}),` (`,t(i.code,{children:`Backdrop<Msg>`}),`) Use .Dialog to block clicks behind the panel.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`body`}),` (`,t(i.code,{children:`|mut ui.View<Msg>| -> ()`}),`) Draw the dialog contents and actions here.`]}}),`
`]}}),`
`,t(i.h2,{id:`usage`,children:`Usage`}),`
`,t(i.p,{children:`Place the panel in a stack. Disable background controls while it is open and return focus to the opener on close.`}),`
`,t(i.p,{get children(){return[`This is a `,t(i.code,{children:`draw`}),` excerpt. Use `,t(i.code,{children:`v`}),` for the view, `,t(i.code,{children:`p = dracula.palette(app.dark)`}),` for colors and `,t(i.code,{children:`s`}),` for the gallery model. Adapt the `,t(i.code,{children:`Msg`}),` variants and handle them in `,t(i.code,{children:`update`}),`.`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`let style = v.style(ui.Style { bg: .Some(p.surface), radius: 16.0 })`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.floating_panel(mut v, "layer", "panel",`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    ui.Box { style, w: .Fixed(380.0), pad: ui.Insets.all(24.0) },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.PanelSpec {}, .Dialog) { mut v =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Close(false))`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`Desktop example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM example`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.txt`,children:`All components`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};