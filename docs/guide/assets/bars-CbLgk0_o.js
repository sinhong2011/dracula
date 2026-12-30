import{pn as e,tn as t}from"./quartzdocs-CYk77kmO.js";import{n,t as r}from"./mdx-head-D6OcuZ9i.js";var i=[{depth:2,id:`draculamirroredbars`,text:`dracula.mirrored_bars`},{depth:2,id:`usage`,text:`Usage`}],a={title:`Mirrored bars`,description:`Compare incoming and outgoing traffic on one axis.`,group:`Charts`,order:38};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`Mirrored bars · Dracula`,description:`Compare incoming and outgoing traffic on one axis.`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=en#bars`,children:`Interactive example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L73`,children:`Source`})]}}),`
`,t(i.p,{get children(){return[`Run `,t(i.code,{children:`dracula gallery`}),` with the `,t(i.a,{href:`/dracula/guide/installation`,children:`CLI`}),` or `,t(i.a,{href:`/dracula/guide/package`,children:`add the Git dependency`}),`.`]}}),`
`,t(i.h2,{id:`draculamirroredbars`,children:`dracula.mirrored_bars`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn mirrored_bars<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    upper: [u64], lower: [u64], colors: BarColors, count: u64, active: bool = true)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) Current view passed to draw.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) Stable ID within the parent.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`size`}),` (`,t(i.code,{children:`ui.Size`}),`) Chart width and height in points.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`upper`}),` (`,t(i.code,{children:`[u64]`}),`) Values that extend above the axis.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`lower`}),` (`,t(i.code,{children:`[u64]`}),`) Values that extend below the axis.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`colors`}),` (`,t(i.code,{children:`BarColors`}),`) Colors for both series, the tracks and the axis.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`count`}),` (`,t(i.code,{children:`u64`}),`) Expected length of each series.`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`active`}),` (`,t(i.code,{children:`bool`}),`) Defaults to true. Set false to show only the grid.`]}}),`
`]}}),`
`,t(i.h2,{id:`usage`,children:`Usage`}),`
`,t(i.p,{children:`Pair the samples by index. Both series use the same peak, so equal values produce equal bar lengths.`}),`
`,t(i.p,{get children(){return[`This is a `,t(i.code,{children:`draw`}),` excerpt. Use `,t(i.code,{children:`v`}),` for the view, `,t(i.code,{children:`p = dracula.palette(app.dark)`}),` for colors and `,t(i.code,{children:`s`}),` for the gallery model. Adapt the `,t(i.code,{children:`Msg`}),` variants and handle them in `,t(i.code,{children:`update`}),`.`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.mirrored_bars(mut v, "traffic", ui.Size { w: 280.0, h: 96.0 },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    [24u64, 14, 38, 28, 26, 16, 12, 22, 28, 37, 30, 22, 17, 15, 8, 12, 14, 10,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        7, 11, 16, 28, 22, 29, 37, 32, 30, 45, 48, 37, 40, 28, 31, 21, 19, 10],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    [12u64, 16, 25, 18, 31, 15, 19, 25, 21, 30, 14, 11, 9, 17, 28, 19, 15, 12,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        18, 13, 20, 17, 11, 32, 24, 23, 17, 19, 12, 16, 29, 32, 25, 18, 12, 8],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.BarColors { upper: p.accent, lower: p.warning,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        track: p.canvas, axis: p.surface }, 36)`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`Desktop example`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM example`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.txt`,children:`All components`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};