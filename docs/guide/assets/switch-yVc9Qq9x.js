import{pn as e,tn as t}from"./quartzdocs-CYk77kmO.js";import{n,t as r}from"./mdx-head-D6OcuZ9i.js";var i=[{depth:2,id:`draculatoggle`,text:`dracula.toggle`},{depth:2,id:`usage`,text:`Usage`}],a={title:`Switch`,description:`Turn automatic saving on or off.`,group:`Controls`,order:12};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`Switch · Dracula`,description:`Turn automatic saving on or off.`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=en#switch`,children:`Interactive example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L39`,children:`Source`})]}}),`
`,t(i.p,{get children(){return[`Run `,t(i.code,{children:`dracula gallery`}),` with the `,t(i.a,{href:`/dracula/guide/installation`,children:`CLI`}),` or `,t(i.a,{href:`/dracula/guide/package`,children:`add the Git dependency`}),`.`]}}),`
`,t(i.h2,{id:`draculatoggle`,children:`dracula.toggle`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn toggle<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, key: str, label: str, checked: bool, move action: Msg,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    spec: ToggleSpec,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) Current view passed to draw.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) Stable ID within the parent.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`label`}),` (`,t(i.code,{children:`str`}),`) Accessible name for the switch.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`checked`}),` (`,t(i.code,{children:`bool`}),`) Current on or off state.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`action`}),` (`,t(i.code,{children:`Msg`}),`) Message to toggle the value in your model.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`ToggleSpec`}),`) Track colors, thumb, size, hit height and disabled state.`]}}),`
`]}}),`
`,t(i.h2,{id:`usage`,children:`Usage`}),`
`,t(i.p,{children:`Draw the visible label beside the switch. Pass the same text to label for screen readers.`}),`
`,t(i.p,{get children(){return[`This is a `,t(i.code,{children:`draw`}),` excerpt. Use `,t(i.code,{children:`v`}),` for the view, `,t(i.code,{children:`p = dracula.palette(app.dark)`}),` for colors and `,t(i.code,{children:`s`}),` for the gallery model. Adapt the `,t(i.code,{children:`Msg`}),` variants and handle them in `,t(i.code,{children:`update`}),`.`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.toggle(mut v, "auto", "Save automatically", s.auto_save, Msg.Toggle,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.ToggleSpec { on: p.accent, off: p.line,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        thumb: if s.auto_save { p.on_accent } else { p.surface } })`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`Desktop example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM example`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.txt`,children:`All components`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};