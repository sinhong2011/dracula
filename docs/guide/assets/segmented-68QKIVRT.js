import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculasegmented`,text:`dracula.segmented`},{depth:2,id:`用法`,text:`用法`}],a={title:`分段選項`,description:`切換日、週、月三種範圍。`,group:`控制項`,order:15};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`分段選項 · Dracula`,description:`切換日、週、月三種範圍。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#segmented`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L125`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculasegmented`,children:`dracula.segmented`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn segmented<Msg>(mut v: ui.View<Msg>, key: str, labels: [str], values: [i32],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    selected: i32, spec: SegmentSpec, pick: |i32| -> Msg)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父層中保持不變的識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`labels`}),` (`,t(i.code,{children:`[str]`}),`) 依顯示順序排列的選項文字。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`values`}),` (`,t(i.code,{children:`[i32]`}),`) 依相同順序為每個選項指定整數。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`selected`}),` (`,t(i.code,{children:`i32`}),`) 要標示的值。找不到時不選取任何項目。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`SegmentSpec`}),`) 各段寬度、顏色與字型。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`pick`}),` (`,t(i.code,{children:`|i32| -> Msg`}),`) 將選定的值轉換成訊息。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`每個選項配一個不重複的整數。切換語言時只更新文字，保留原值。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.segmented(mut v, "range", ["Day", "Week", "Month"], [0i32, 1i32, 2i32],`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    s.range, dracula.SegmentSpec { cell: 78.0, track: p.canvas, text: p.ink,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        thumb: p.accent, selected: p.on_accent }) { value => Msg.Range(value) }`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};