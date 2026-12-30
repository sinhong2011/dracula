import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculapercentslider`,text:`dracula.percent_slider`},{depth:2,id:`用法`,text:`用法`}],a={title:`滑桿`,description:`拖曳滑塊或用方向鍵調整百分比。`,group:`控制項`,order:16};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`滑桿 · Dracula`,description:`拖曳滑塊或用方向鍵調整百分比。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#slider`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L44`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculapercentslider`,children:`dracula.percent_slider`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn percent_slider<Msg>(mut v: ui.View<Msg>, key: str, label: str, value: i32,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    live: bool, spec: PercentSpec, change: |PercentChange| -> Msg)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父層中保持不變的識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`label`}),` (`,t(i.code,{children:`str`}),`) 供輔助技術讀取的滑桿名稱。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`value`}),` (`,t(i.code,{children:`i32`}),`) 整數百分比，限制在 0 到 100 之間。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`live`}),` (`,t(i.code,{children:`bool`}),`) 拖曳時為 true，放開或取消時設為 false。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`PercentSpec`}),`) 寬度、顏色，以及選用的刻度與滾輪輸入。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`change`}),` (`,t(i.code,{children:`|PercentChange| -> Msg`}),`) 將 .Set、.Drag 或 .Wheel 轉換成訊息。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`儲存 .Drag 的兩個欄位。下次繪製時傳回 live，讓滑塊在拖曳時緊跟指標。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.percent_slider(mut v, "level", "Slider", s.level, s.live,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.PercentSpec { width: 220.0, track: p.line, fill: p.accent }) { change =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    Msg.Slide(change)`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};