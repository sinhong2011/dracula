import{pn as e,tn as t}from"./quartzdocs-DLkbaSfq.js";import{n,t as r}from"./mdx-head-5RcEuoT9.js";var i=[{depth:2,id:`创建项目`,text:`创建项目`},{depth:2,id:`窗口如何工作`,text:`窗口如何工作`},{depth:2,id:`选择版本`,text:`选择版本`}],a={group:`快速开始`,title:`认识 Dracula`,description:`用 Blood 开发 Windows 和 macOS 原生桌面应用。`,order:1};function o(e){let i={a:`a`,code:`code`,h2:`h2`,li:`li`,ol:`ol`,p:`p`,...n(),...e.components};return[t(r,{title:`认识 Dracula · Dracula`,description:`用 Blood 开发 Windows 和 macOS 原生桌面应用。`}),`
`,t(i.p,{get children(){return[`先在浏览器中试试`,t(i.a,{href:`/dracula/guide/zh-hans/components/switch`,children:`开关`}),`，再做一个桌面计数器。切换语言或主题时，计数器会保留当前的数字。`]}}),`
`,t(i.h2,{id:`创建项目`,children:`创建项目`}),`
`,t(i.ol,{get children(){return[`
`,t(i.li,{get children(){return[t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`安装 CLI`}),`，运行 `,t(i.code,{children:`dracula doctor`}),` 检查原生构建工具。`]}}),`
`,t(i.li,{get children(){return[`用 `,t(i.code,{children:`minimal`}),` 模板`,t(i.a,{href:`/dracula/guide/zh-hans/first-app`,children:`创建第一个应用`}),`，看看点击按钮后，界面上的数字如何更新。`]}}),`
`,t(i.li,{get children(){return[`浏览`,t(i.a,{href:`https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans`,children:`组件库`}),`。每个示例都有交互式预览、Blood 代码和参数说明。`]}}),`
`]}}),`
`,t(i.p,{get children(){return[`已有 Blood 项目？请按照`,t(i.a,{href:`/dracula/guide/zh-hans/adoption`,children:`接入指南`}),`将 Dracula 添加到现有工作区。`]}}),`
`,t(i.h2,{id:`窗口如何工作`,children:`窗口如何工作`}),`
`,t(i.p,{get children(){return[t(i.code,{children:`Model`}),` 存储数据，`,t(i.code,{children:`draw`}),` 读取数据并绘制界面。用户操作组件时，组件会发送消息，由 `,t(i.code,{children:`update`}),` 更新数据。Dracula 负责管理窗口、输入和过渡动画。`]}}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/starter/main.blood`,children:`待办清单`}),`展示了这些部分如何配合。也可以试试`,t(i.a,{href:`/dracula/guide/zh-hans/components/field`,children:`输入框`}),`和`,t(i.a,{href:`/dracula/guide/zh-hans/components/tabs`,children:`标签页`}),`，看看其他组件如何沿用这套做法。`]}}),`
`,t(i.h2,{id:`选择版本`,children:`选择版本`}),`
`,t(i.p,{get children(){return[t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/tag/v0.7.0`,children:`v0.7.0 发行版`}),`收录 65 个组件示例。运行 `,t(i.code,{children:`dracula gallery`}),` 在桌面上试用，或运行 `,t(i.code,{children:`dracula docs --full`}),` 阅读完整离线文档。`]}}),`
`,t(i.p,{get children(){return[`Daybook 的 13 个示例包括`,t(i.a,{href:`/dracula/guide/zh-hans/components/approval-card`,children:`审批卡`}),`、`,t(i.a,{href:`/dracula/guide/zh-hans/components/command-bar`,children:`命令栏`}),`和`,t(i.a,{href:`/dracula/guide/zh-hans/components/calendar`,children:`日历`}),`。`]}}),`
`,t(i.p,{get children(){return[`Dracula v0.7.0 已收录 Daybook。搭配 Blood 0.0.30，运行 `,t(i.code,{children:`dracula run --example daybook`}),` 即可体验。`,t(i.a,{href:`/dracula/guide/zh-hans/desktop-services`,children:`桌面服务指南`}),`涵盖单实例、深链接、文件关联、系统凭据、权限管理、HTTP 和 WebSocket。`]}}),`
`,t(i.p,{get children(){return[`试试 `,t(i.a,{href:`/dracula/guide/zh-hans/daybook`,children:`Daybook 的原生界面`}),`，在同一份 Blood 日程表中混用 WinUI 3 控件或 macOS Liquid Glass。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};