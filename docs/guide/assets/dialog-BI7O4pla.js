import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`draculafloatingpanel`,text:`dracula.floating_panel`},{depth:2,id:`用法`,text:`用法`}],a={title:`對話框`,description:`開啟對話框，選擇確認或取消。`,group:`狀態回饋`,order:50};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,p:`p`,pre:`pre`,span:`span`,ul:`ul`,...n(),...e.components};return[t(r,{title:`對話框 · Dracula`,description:`開啟對話框，選擇確認或取消。`}),`
`,t(i.p,{get children(){return[`Blood 0.0.26 · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#dialog`,children:`互動範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/controls.blood#L90`,children:`原始碼`})]}}),`
`,t(i.p,{get children(){return[`透過 `,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`CLI`}),` 執行 `,t(i.code,{children:`dracula gallery`}),`，或`,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`加入 Git 相依套件`}),`。`]}}),`
`,t(i.h2,{id:`draculafloatingpanel`,children:`dracula.floating_panel`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`pub fn floating_panel<Msg>(`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    mut v: ui.View<Msg>, layer: str, key: str, box: ui.Box, spec: PanelSpec,`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    move backdrop: Backdrop<Msg>, body: |mut ui.View<Msg>| -> (),`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`)`})}})]}})}}),`
`,t(i.ul,{get children(){return[`
`,t(i.li,{get children(){return[t(i.code,{children:`v`}),` (`,t(i.code,{children:`ui.View<Msg>`}),`) 傳入 draw 的目前檢視。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`layer`}),` (`,t(i.code,{children:`str`}),`) 浮層與背景遮罩的識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`key`}),` (`,t(i.code,{children:`str`}),`) 浮層中 position 節點下的面板識別碼。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`box`}),` (`,t(i.code,{children:`ui.Box`}),`) 面板的尺寸、間距與樣式。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`spec`}),` (`,t(i.code,{children:`PanelSpec`}),`) 位置、捲動、遮罩與陰影。預設置中。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`backdrop`}),` (`,t(i.code,{children:`Backdrop<Msg>`}),`) 使用 .Dialog 攔截面板後方的點擊。`]}}),`
`,t(i.li,{get children(){return[t(i.code,{children:`body`}),` (`,t(i.code,{children:`|mut ui.View<Msg>| -> ()`}),`) 在此繪製對話框內容與操作按鈕。`]}}),`
`]}}),`
`,t(i.h2,{id:`用法`,children:`用法`}),`
`,t(i.p,{children:`在堆疊中顯示對話框，開啟時停用背景控制項，關閉後將焦點還給原按鈕。`}),`
`,t(i.p,{get children(){return[`這段 `,t(i.code,{children:`draw`}),` 範例用 `,t(i.code,{children:`v`}),` 表示檢視，`,t(i.code,{children:`p = dracula.palette(app.dark)`}),` 取得色盤，`,t(i.code,{children:`s`}),` 表示模型。請依應用程式調整 `,t(i.code,{children:`Msg`}),`，並在 `,t(i.code,{children:`update`}),` 處理訊息。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`let style = v.style(ui.Style { bg: .Some(p.surface), radius: 16.0 })`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula.floating_panel(mut v, "layer", "panel",`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    ui.Box { style, w: .Fixed(380.0), pad: ui.Insets.all(24.0) },`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.PanelSpec {}, .Dialog) { mut v =>`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    dracula.action(mut v, p, "cancel", "Cancel", .Plain, Msg.Close(false))`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood`,children:`桌面版範例`}),` · `,t(i.a,{href:`https://github.com/sinhong2011/dracula/tree/main/web/gallery/app`,children:`WASM 範例`}),` · `,t(i.a,{href:`https://sinhong2011.github.io/dracula/llms.zh-Hant.txt`,children:`全部元件`})]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};