import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculaprogress`,text:`dracula.progress`},{depth:2,id:`用法`,text:`用法`}],a={title:`進度條`,description:`用 −10 和 +10 調整百分比，觀察進度條的長度。`,group:`圖表`,order:40};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`進度條 · Dracula`,description:`用 −10 和 +10 調整百分比，觀察進度條的長度。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#progress`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L14`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculaprogress`,children:`dracula.progress`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn progress<Msg>(mut v: ui.View<Msg>, key: str, fill_key: str, size: ui.Size,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    track: ui.Color, ink: ui.Color, value: f32, total: f32 = 1.0, live: bool = false)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 整條軌道的識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`fill_key`}),` (`,t(i.code,{children:`str`}),`) 填滿區域的子識別碼，可在測試中量測寬度。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`size`}),` (`,t(i.code,{children:`ui.Size`}),`) 進度條的總寬與厚度，單位為點。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`track`}),` (`,t(i.code,{children:`ui.Color`}),`) 未填滿部分的顏色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`ink`}),` (`,t(i.code,{children:`ui.Color`}),`) 已完成部分的顏色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`value`}),` (`,t(i.code,{children:`f32`}),`) 完成量，單位與 total 相同。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`total`}),` (`,t(i.code,{children:`f32`}),`) 總量預設為 1.0。使用百分比時傳入 100.0。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`live`}),` (`,t(i.code,{children:`bool`}),`) 在 main 分支上，拖曳期間或數值已有動畫時傳入 true。預設為 false。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`直接傳入完成量與總量。進度條最長填至全寬，總量小於或等於零時顯示空白軌道。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.progress(mut v, "bar", "filled", ui.Size { w: 280.0, h: 8.0 },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    p.line, p.accent, s.level.to_f32(), 100.0)`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};