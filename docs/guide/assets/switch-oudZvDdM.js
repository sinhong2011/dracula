import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculatoggle`,text:`dracula.toggle`},{depth:2,id:`用法`,text:`用法`}],a={title:`開關`,description:`開啟或關閉自動儲存。`,group:`控制項`,order:12};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`開關 · Dracula`,description:`開啟或關閉自動儲存。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#switch`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L39`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculatoggle`,children:`dracula.toggle`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn toggle<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, key: str, label: str, checked: bool, move action: Msg,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    spec: ToggleSpec,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 在父層中保持不變的識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`label`}),` (`,t(i.code,{children:`str`}),`) 供輔助技術讀取的開關名稱。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`checked`}),` (`,t(i.code,{children:`bool`}),`) 目前的開關狀態。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`action`}),` (`,t(i.code,{children:`Msg`}),`) 用於切換模型中布林值的訊息。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`ToggleSpec`}),`) 軌道顏色、滑塊、尺寸、點擊區高度與停用狀態。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`在開關旁顯示說明文字，並將相同文字傳給 label，供螢幕閱讀器使用。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.toggle(mut v, "auto", "Save automatically", s.auto_save, Msg.Toggle,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.ToggleSpec { on: p.accent, off: p.line,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`        thumb: if s.auto_save { p.on_accent } else { p.surface } })`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};