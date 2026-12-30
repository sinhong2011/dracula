import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculafield`,text:`dracula.field`},{depth:2,id:`用法`,text:`用法`}],a={title:`輸入框`,description:`輸入訊息後按 Enter 送出。`,group:`控制項`,order:17};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`輸入框 · Dracula`,description:`輸入訊息後按 Enter 送出。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#field`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/kit.blood#L154`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculafield`,children:`dracula.field`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn field<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, p: Palette, key: str, hint: str, model: ui.TextField,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    move submit: Msg, edit: |move ui.FieldChange| -> Msg,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`p`}),` (`,t(i.code,{children:`Palette`}),`) 由 dracula.palette(app.dark) 取得的主題色。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 輸入框本身的識別碼，可用來要求焦點。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`hint`}),` (`,t(i.code,{children:`str`}),`) 輸入框為空時顯示的提示文字。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`model`}),` (`,t(i.code,{children:`ui.TextField`}),`) 文字、選取範圍與輸入法組字狀態。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`submit`}),` (`,t(i.code,{children:`Msg`}),`) 完成組字後按 Enter 送出的訊息。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`edit`}),` (`,t(i.code,{children:`|move ui.FieldChange| -> Msg`}),`) 將每次編輯包裝成應用程式訊息。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`用 s.draft.apply_change 套用編輯。若另設送出按鈕，先確認 marked_line 為空，避免中斷組字。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.field(mut v, p, "text", "Type a message", s.draft, Msg.Submit) { move change =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    Msg.Edit(move change)`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};