import{pn as e,tn as t}from"./quartzdocs-DjSzZgpF.js";import{n,t as r}from"./mdx-head-BOrieKiG.js";var i=[{depth:2,id:`建立專案`,text:`建立專案`},{depth:2,id:`視窗如何運作`,text:`視窗如何運作`},{depth:2,id:`選擇版本`,text:`選擇版本`}],a={group:`快速開始`,title:`認識 Dracula`,description:`用 Blood 開發 Windows 和 macOS 原生桌面應用程式。`,order:1};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,ol:`ol`,p:`p`,...n(),...e.components};return[t(r,{title:`認識 Dracula · Dracula`,description:`用 Blood 開發 Windows 和 macOS 原生桌面應用程式。`}),`
`,t(i.p,{get children(){return[`先在瀏覽器試試`,t(i.a,{href:`/dracula/guide/zh-hant/components/switch`,children:`開關`}),`，再做一個桌面計數器。切換語言或外觀時，計數器會保留目前的數字。`]}}),`
`,t(i.h2,{id:`建立專案`,children:`建立專案`}),`
`,t(i.ol,{get children(){return[`
`,t(i.li,{get children(){return[t(i.a,{href:`/dracula/guide/zh-hant/installation`,children:`安裝 CLI`}),`，執行 `,t(i.code,{children:`dracula doctor`}),` 檢查原生建置工具。`]}}),`
`,t(i.li,{get children(){return[`用 `,t(i.code,{children:`minimal`}),` 範本`,t(i.a,{href:`/dracula/guide/zh-hant/first-app`,children:`建立第一個應用程式`}),`，看看按下按鈕後，畫面上的數字如何更新。`]}}),`
`,t(i.li,{get children(){return[`瀏覽`,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant`,children:`元件庫`}),`。每個範例都有互動預覽、Blood 程式碼和參數說明。`]}}),`
`]}}),`
`,t(i.p,{get children(){return[`已有 Blood 專案？請依照`,t(i.a,{href:`/dracula/guide/zh-hant/adoption`,children:`接入指南`}),`將 Dracula 加入現有工作區。`]}}),`
`,t(i.h2,{id:`視窗如何運作`,children:`視窗如何運作`}),`
`,t(i.p,{get children(){return[t(i.code,{children:`Model`}),` 儲存資料，`,t(i.code,{children:`draw`}),` 讀取資料並繪製畫面。使用者操作元件時，元件會送出訊息，由 `,t(i.code,{children:`update`}),` 更新資料。Dracula 負責管理視窗、輸入和轉場。`]}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/starter/main.blood`,children:`待辦清單`}),`展示了這些部分如何配合。也可以試試`,t(i.a,{href:`/dracula/guide/zh-hant/components/field`,children:`輸入欄位`}),`和`,t(i.a,{href:`/dracula/guide/zh-hant/components/tabs`,children:`分頁`}),`，看看其他元件如何沿用這套做法。`]}}),`
`,t(i.h2,{id:`選擇版本`,children:`選擇版本`}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/tag/v0.7.0`,children:`v0.7.0 發行版`}),`收錄 65 個元件範例。執行 `,t(i.code,{children:`dracula gallery`}),` 在桌面上試用，或執行 `,t(i.code,{children:`dracula docs --full`}),` 閱讀完整離線文件。`]}}),`
`,t(i.p,{get children(){return[`Daybook 的 13 個範例包括`,t(i.a,{href:`/dracula/guide/zh-hant/components/approval-card`,children:`核准卡`}),`、`,t(i.a,{href:`/dracula/guide/zh-hant/components/command-bar`,children:`指令列`}),`和`,t(i.a,{href:`/dracula/guide/zh-hant/components/calendar`,children:`月曆`}),`。`]}}),`
`,t(i.p,{get children(){return[`Dracula v0.7.0 已收錄 Daybook。搭配 Blood 0.0.30，執行 `,t(i.code,{children:`dracula run --example daybook`}),` 即可體驗。`,t(i.a,{href:`/dracula/guide/zh-hant/desktop-services`,children:`桌面服務指南`}),`涵蓋單一實例、深連結、檔案關聯、系統憑證、權限管理、HTTP 和 WebSocket。`]}}),`
`,t(i.p,{get children(){return[`試試 `,t(i.a,{href:`/dracula/guide/zh-hant/daybook`,children:`Daybook 的原生介面`}),`，在同一份 Blood 行程表中混用 WinUI 3 控制項或 macOS Liquid Glass。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};