import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculamirroredbars`,text:`dracula.mirrored_bars`},{depth:2,id:`用法`,text:`用法`}],a={title:`雙向長條圖`,description:`沿著同一條中軸比較傳入與傳出流量。`,group:`圖表`,order:38};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`雙向長條圖 · Dracula`,description:`沿著同一條中軸比較傳入與傳出流量。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#bars`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/charts.blood#L73`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculamirroredbars`,children:`dracula.mirrored_bars`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn mirrored_bars<Msg>(mut v: ui.View<Msg>, key: str, size: ui.Size,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    upper: [u64], lower: [u64], colors: BarColors, count: u64, active: bool = true)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父層中保持不變的識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`size`}),` (`,t(i.code,{children:`ui.Size`}),`) 圖表的寬度與高度，單位為點。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`upper`}),` (`,t(i.code,{children:`[u64]`}),`) 從中軸向上延伸的數值。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`lower`}),` (`,t(i.code,{children:`[u64]`}),`) 從中軸向下延伸的數值。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`colors`}),` (`,t(i.code,{children:`BarColors`}),`) 兩組長條、底軌與中軸的顏色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`count`}),` (`,t(i.code,{children:`u64`}),`) 每組資料的預期長度。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`active`}),` (`,t(i.code,{children:`bool`}),`) 預設為 true。設為 false 時只顯示格線。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`依索引配對上下兩組資料。兩者共用峰值，數值相同的長條會等長。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.mirrored_bars(mut v, "traffic", ui.Size { w: 280.0, h: 96.0 },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    [24u64, 14, 38, 28, 26, 16, 12, 22, 28, 37, 30, 22, 17, 15, 8, 12, 14, 10,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        7, 11, 16, 28, 22, 29, 37, 32, 30, 45, 48, 37, 40, 28, 31, 21, 19, 10],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    [12u64, 16, 25, 18, 31, 15, 19, 25, 21, 30, 14, 11, 9, 17, 28, 19, 15, 12,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        18, 13, 20, 17, 11, 32, 24, 23, 17, 19, 12, 16, 29, 32, 25, 18, 12, 8],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.BarColors { upper: p.accent, lower: p.warning,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        track: p.canvas, axis: p.surface }, 36)`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};