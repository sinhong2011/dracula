import{pn as e,tn as t}from"./quartzdocs-DzRDkJSE.js";import{n,t as r}from"./mdx-head-CPBhXcrN.js";var i=[{depth:2,id:`準備工作區`,text:`準備工作區`},{depth:2,id:`複製與驗證`,text:`複製與驗證`},{depth:2,id:`加入-ai-程式設計助理指引`,text:`加入 AI 程式設計助理指引`},{depth:2,id:`更新本機副本`,text:`更新本機副本`}],a={group:`使用指南`,title:`接入現有專案`,description:`將 Dracula 原始碼加入工作區，保留原有的建置腳本和事件迴圈。`,order:5};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,...n(),...e.components};return[t(r,{title:`接入現有專案 · Dracula`,description:`將 Dracula 原始碼加入工作區，保留原有的建置腳本和事件迴圈。`}),`
`,t(i.p,{get children(){return[`使用`,t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`原生 v0.6.0 CLI`}),` 和 Blood 0.0.30，將 Dracula 原始碼複製到工作區。若希望讓 Blood 透過 `,t(i.code,{children:`package.lock`}),` 管理版本，請參閱 `,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`Git 依賴指南`}),`。`]}}),`
`,t(i.h2,{id:`準備工作區`,children:`準備工作區`}),`
`,t(i.p,{get children(){return[`在應用程式根目錄開啟終端機，確認該目錄下有 `,t(i.code,{children:`workspace.blood`}),` 和 `,t(i.code,{children:`package.blood`}),`。下方指令中的 `,t(i.code,{children:`.`}),` 代表目前目錄。`]}}),`
`,t(i.p,{get children(){return[`在 `,t(i.code,{children:`workspace.blood`}),` 保留既有成員，加入 `,t(i.code,{children:`pkg/dracula`}),`。若原本只有根套件，設定如下。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`blood`,get children(){return t(i.code,{class:`language-blood`,get children(){return[t(i.span,{class:`tok-name`,children:`Workspace`}),` {
    members: [`,t(i.span,{class:`tok-string`,children:`"."`}),`, `,t(i.span,{class:`tok-string`,children:`"pkg/dracula"`}),`]
    toolchain: `,t(i.span,{class:`tok-string`,children:`"0.0.30"`}),`
}`]}})}}),`
`,t(i.p,{get children(){return[`將以下項目合併到 `,t(i.code,{children:`package.blood`}),` 的 `,t(i.code,{children:`deps`}),`。已宣告的套件只需補齊權限，避免重複加入。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`blood`,get children(){return t(i.code,{class:`language-blood`,get children(){return[t(i.span,{class:`tok-name`,children:`Dep`}),` { name: `,t(i.span,{class:`tok-string`,children:`"dracula"`}),`, allow_ffi: `,t(i.span,{class:`tok-keyword`,children:`true`}),` }
`,t(i.span,{class:`tok-name`,children:`Dep`}),` { name: `,t(i.span,{class:`tok-string`,children:`"ui.app"`}),`, source: .`,t(i.span,{class:`tok-name`,children:`Blood`}),`, allow_ffi: `,t(i.span,{class:`tok-keyword`,children:`true`}),` }
`,t(i.span,{class:`tok-name`,children:`Dep`}),` { name: `,t(i.span,{class:`tok-string`,children:`"ui"`}),`, source: .`,t(i.span,{class:`tok-name`,children:`Blood`}),`, allow_ffi: `,t(i.span,{class:`tok-keyword`,children:`true`}),`, allow_callbacks: [`,t(i.span,{class:`tok-string`,children:`"blood_ui_live_relayout_cb"`}),`] }`]}})}}),`
`,t(i.h2,{id:`複製與驗證`,children:`複製與驗證`}),`
`,t(i.p,{get children(){return[`在應用程式根目錄執行一次 `,t(i.code,{children:`adopt`}),`。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` adopt .`]}})}}),`
`,t(i.p,{get children(){return[`CLI 會將原始碼複製到 `,t(i.code,{children:`pkg/dracula`}),`，並把檔案雜湊值記錄在 `,t(i.code,{children:`dracula.lock`}),`。若任一項已存在，指令就會停止。照原有流程建置原生依賴，再於相同目錄執行檢查。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg lock
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg fetch
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` check `,t(i.span,{class:`tok-keyword`,children:`--frozen`}),`
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` test `,t(i.span,{class:`tok-keyword`,children:`--engine`}),` native `,t(i.span,{class:`tok-keyword`,children:`--frozen`})]}})}}),`
`,t(i.p,{get children(){return[`執行原有的發行建置。檢查並一併提交工作區和套件宣告、複製的原始碼、`,t(i.code,{children:`package.lock`}),` 和 `,t(i.code,{children:`dracula.lock`}),`。`]}}),`
`,t(i.h2,{id:`加入-ai-程式設計助理指引`,children:`加入 AI 程式設計助理指引`}),`
`,t(i.p,{get children(){return[`若需要 `,t(i.code,{children:`.agents/skills/dracula/SKILL.md`}),` 和 `,t(i.code,{children:`llms.txt`}),`，可執行以下指令。已有同名檔案時會保留原內容。執行 `,t(i.code,{children:`dracula docs --full`}),` 可查看完整離線參考。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` skills install`]}})}}),`
`,t(i.h2,{id:`更新本機副本`,children:`更新本機副本`}),`
`,t(i.p,{get children(){return[`安裝目標版本的 CLI，再於應用程式根目錄執行以下指令。`,t(i.code,{children:`sync`}),` 會使用該版 CLI 隨附的原始碼。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` sync .`]}})}}),`
`,t(i.p,{get children(){return[`若 `,t(i.code,{children:`sync`}),` 偵測到本機修改，請先比對差異再重試。更新後重新執行上述檢查。`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/adoption.md`,children:`完整接入指南`}),`也介紹了系統匣選單、鍵盤焦點和自訂事件迴圈的整合方式。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};