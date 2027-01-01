import{pn as e,tn as t}from"./quartzdocs-BmPsxvd6.js";import{n,t as r}from"./mdx-head-DR_FMyEZ.js";var i=[{depth:2,id:`准备工作区`,text:`准备工作区`},{depth:2,id:`复制与验证`,text:`复制与验证`},{depth:2,id:`添加-ai-编程助手指南`,text:`添加 AI 编程助手指南`},{depth:2,id:`更新本地副本`,text:`更新本地副本`}],a={group:`使用指南`,title:`接入现有项目`,description:`将 Dracula 源码加入工作区，保留原有的构建脚本和事件循环。`,order:5};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,...n(),...e.components};return[t(r,{title:`接入现有项目 · Dracula`,description:`将 Dracula 源码加入工作区，保留原有的构建脚本和事件循环。`}),`
`,t(i.p,{get children(){return[`使用`,t(i.a,{href:`/dracula/guide/zh-hans/installation`,children:`原生 v0.6.0 CLI`}),` 和 Blood 0.0.30，将 Dracula 源码复制到工作区。如果希望让 Blood 通过 `,t(i.code,{children:`package.lock`}),` 管理版本，请参阅 `,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`Git 依赖指南`}),`。`]}}),`
`,t(i.h2,{id:`准备工作区`,children:`准备工作区`}),`
`,t(i.p,{get children(){return[`在应用根目录打开终端，确认该目录下有 `,t(i.code,{children:`workspace.blood`}),` 和 `,t(i.code,{children:`package.blood`}),`。以下命令中的 `,t(i.code,{children:`.`}),` 代表当前目录。`]}}),`
`,t(i.p,{get children(){return[`在 `,t(i.code,{children:`workspace.blood`}),` 中保留已有成员，加入 `,t(i.code,{children:`pkg/dracula`}),`。如果原来只有根包，配置如下。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`blood`,get children(){return t(i.code,{class:`language-blood`,get children(){return[t(i.span,{class:`tok-name`,children:`Workspace`}),` {
    members: [`,t(i.span,{class:`tok-string`,children:`"."`}),`, `,t(i.span,{class:`tok-string`,children:`"pkg/dracula"`}),`]
    toolchain: `,t(i.span,{class:`tok-string`,children:`"0.0.30"`}),`
}`]}})}}),`
`,t(i.p,{get children(){return[`将以下条目合并到 `,t(i.code,{children:`package.blood`}),` 的 `,t(i.code,{children:`deps`}),` 中。已声明的包只需补齐权限，避免重复添加。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`blood`,get children(){return t(i.code,{class:`language-blood`,get children(){return[t(i.span,{class:`tok-name`,children:`Dep`}),` { name: `,t(i.span,{class:`tok-string`,children:`"dracula"`}),`, allow_ffi: `,t(i.span,{class:`tok-keyword`,children:`true`}),` }
`,t(i.span,{class:`tok-name`,children:`Dep`}),` { name: `,t(i.span,{class:`tok-string`,children:`"ui.app"`}),`, source: .`,t(i.span,{class:`tok-name`,children:`Blood`}),`, allow_ffi: `,t(i.span,{class:`tok-keyword`,children:`true`}),` }
`,t(i.span,{class:`tok-name`,children:`Dep`}),` { name: `,t(i.span,{class:`tok-string`,children:`"ui"`}),`, source: .`,t(i.span,{class:`tok-name`,children:`Blood`}),`, allow_ffi: `,t(i.span,{class:`tok-keyword`,children:`true`}),`, allow_callbacks: [`,t(i.span,{class:`tok-string`,children:`"blood_ui_live_relayout_cb"`}),`] }`]}})}}),`
`,t(i.h2,{id:`复制与验证`,children:`复制与验证`}),`
`,t(i.p,{get children(){return[`在应用根目录运行一次 `,t(i.code,{children:`adopt`}),`。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` adopt .`]}})}}),`
`,t(i.p,{get children(){return[`CLI 会将源码复制到 `,t(i.code,{children:`pkg/dracula`}),`，并把文件哈希值记录在 `,t(i.code,{children:`dracula.lock`}),` 中。如果其中任何一项已存在，命令就会停止。按原有流程构建原生依赖，再在同一目录运行检查。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg lock
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg fetch
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` check `,t(i.span,{class:`tok-keyword`,children:`--frozen`}),`
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` test `,t(i.span,{class:`tok-keyword`,children:`--engine`}),` native `,t(i.span,{class:`tok-keyword`,children:`--frozen`})]}})}}),`
`,t(i.p,{get children(){return[`执行原有的发布构建。检查并一起提交工作区配置、包清单、复制的源码、`,t(i.code,{children:`package.lock`}),` 和 `,t(i.code,{children:`dracula.lock`}),`。`]}}),`
`,t(i.h2,{id:`添加-ai-编程助手指南`,children:`添加 AI 编程助手指南`}),`
`,t(i.p,{get children(){return[`如需 `,t(i.code,{children:`.agents/skills/dracula/SKILL.md`}),` 和 `,t(i.code,{children:`llms.txt`}),`，可运行以下命令。已有同名文件时会保留原内容。运行 `,t(i.code,{children:`dracula docs --full`}),` 可查看完整离线参考。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` skills install`]}})}}),`
`,t(i.h2,{id:`更新本地副本`,children:`更新本地副本`}),`
`,t(i.p,{get children(){return[`安装目标版本的 CLI，再在应用根目录运行以下命令。`,t(i.code,{children:`sync`}),` 会使用该版 CLI 随附的源码。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` sync .`]}})}}),`
`,t(i.p,{get children(){return[`如果 `,t(i.code,{children:`sync`}),` 检测到本地修改，请先比对差异再重试。更新后重新运行上述检查。`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/adoption.md`,children:`完整接入指南（繁体中文）`}),`还介绍了系统托盘菜单、键盘焦点和自定义事件循环的集成方式。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};