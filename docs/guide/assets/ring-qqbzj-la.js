import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculaprogressring`,text:`dracula.progress_ring`},{depth:2,id:`用法`,text:`用法`}],a={title:`進度環`,description:`按 +10 讓圓弧順時針延伸，按 −10 縮短圓弧。`,group:`圖表`,order:39};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`進度環 · Dracula`,description:`按 +10 讓圓弧順時針延伸，按 −10 縮短圓弧。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#ring`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L4`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculaprogressring`,children:`dracula.progress_ring`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn progress_ring<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, key: str, size: ui.Size, track: ui.Color, ink: ui.Color,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    value: f32, total: f32 = 1.0, width: f32 = 3.0, live: bool = false,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父層中保持不變的識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`size`}),` (`,t(i.code,{children:`ui.Size`}),`) 畫布尺寸，單位為點。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`track`}),` (`,t(i.code,{children:`ui.Color`}),`) 未填滿部分的顏色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`ink`}),` (`,t(i.code,{children:`ui.Color`}),`) 已完成部分的顏色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`value`}),` (`,t(i.code,{children:`f32`}),`) 完成量，單位與 total 相同。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`total`}),` (`,t(i.code,{children:`f32`}),`) 總量預設為 1.0。使用百分比時傳入 100.0。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`width`}),` (`,t(i.code,{children:`f32`}),`) 線寬預設為 3.0 點。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`live`}),` (`,t(i.code,{children:`bool`}),`) 在 main 分支上，拖曳期間或數值已有動畫時傳入 true。預設為 false。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`使用正方形畫布可讓四邊留白一致。進度環會配合短邊縮放，從頂端開始繪製。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.progress_ring(mut v, "ring", ui.Size { w: 80.0, h: 80.0 },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    p.line, p.accent, s.level.to_f32(), 100.0, 6.0)`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};