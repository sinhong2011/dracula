import{pn as e,tn as t}from"./quartzdocs-0wlrCBs4.js";import{n,t as r}from"./mdx-head-BDOZkcR6.js";var i=[{depth:2,id:`準備工作區`,text:`準備工作區`},{depth:2,id:`複製與驗證`,text:`複製與驗證`},{depth:2,id:`更新本機副本`,text:`更新本機副本`}],a={group:`使用指南`,title:`接入現有專案`,description:`將 Dracula 原始碼加入工作區，保留原有的建置腳本和事件迴圈。`,order:5};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,strong:`strong`,...n(),...e.components};return[t(r,{title:`接入現有專案 · Dracula`,description:`將 Dracula 原始碼加入工作區，保留原有的建置腳本和事件迴圈。`}),`
`,t(i.p,{get children(){return[`用 `,t(i.code,{children:`adopt`}),` 將框架原始碼和應用程式放在一起。若希望由 Blood 下載框架，請改用 `,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`Git 依賴`}),`。`]}}),`
`,t(i.h2,{id:`準備工作區`,children:`準備工作區`}),`
`,t(i.p,{get children(){return[`以下範例使用 PowerShell 7 和 Blood 0.0.26。將 `,t(i.code,{children:`MyApp`}),` 和 Dracula 原始碼目錄放在同一層，確認 `,t(i.code,{children:`MyApp`}),` 根目錄下有 `,t(i.code,{children:`workspace.blood`}),` 和 `,t(i.code,{children:`package.blood`}),`。`]}}),`
`,t(i.p,{get children(){return[`在 `,t(i.code,{children:`workspace.blood`}),` 保留既有成員，加入 `,t(i.code,{children:`pkg/dracula`}),`。若原本只有根套件，設定如下。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`Workspace {`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    members: [".", "pkg/dracula"]`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    toolchain: "0.0.26"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[`將以下項目合併到 `,t(i.code,{children:`package.blood`}),` 的 `,t(i.code,{children:`deps`}),`。已宣告的套件只需補齊權限，避免重複加入。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`Dep { name: "dracula", allow_ffi: true }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`Dep { name: "ui.app", source: .Blood, allow_ffi: true }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }`})}})]}})}}),`
`,t(i.h2,{id:`複製與驗證`,children:`複製與驗證`}),`
`,t(i.p,{get children(){return[`在 `,t(i.strong,{children:`Dracula 根目錄`}),` 執行一次以下指令。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return t(i.span,{class:`line`,get children(){return t(i.span,{children:`./dracula.ps1 adopt ../MyApp`})}})}})}}),`
`,t(i.p,{get children(){return[`CLI 會將原始碼複製到 `,t(i.code,{children:`pkg/dracula`}),`，並把檔案雜湊值記錄在 `,t(i.code,{children:`dracula.lock`}),`。若任一項已存在，指令就會停止。先照原有流程建置原生依賴，再切換到應用程式目錄執行檢查。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`Set-Location -LiteralPath ../MyApp`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood pkg lock`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood pkg fetch`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood check --frozen`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood test --engine native --frozen`})}})]}})}}),`
`,t(i.p,{get children(){return[`執行原有的發行建置。檢查並一併提交工作區和套件宣告、複製的原始碼、`,t(i.code,{children:`package.lock`}),` 和 `,t(i.code,{children:`dracula.lock`}),`。`]}}),`
`,t(i.h2,{id:`更新本機副本`,children:`更新本機副本`}),`
`,t(i.p,{children:`將 Dracula 切換到目標版本，再從 Dracula 根目錄執行以下指令。`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return t(i.span,{class:`line`,get children(){return t(i.span,{children:`./dracula.ps1 sync ../MyApp`})}})}})}}),`
`,t(i.p,{get children(){return[`若 `,t(i.code,{children:`sync`}),` 偵測到本機修改，請先比對差異再重試。更新後重新執行上述檢查。`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/docs/adoption.md`,children:`完整接入指南`}),`也介紹了系統匣選單、鍵盤焦點和自訂事件迴圈的整合方式。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};