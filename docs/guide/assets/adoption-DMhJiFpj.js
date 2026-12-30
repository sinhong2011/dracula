import{pn as e,tn as t}from"./quartzdocs-C6RQOa4w.js";import{n,t as r}from"./mdx-head-BL61cu2G.js";var i=[{depth:2,id:`准备工作区`,text:`准备工作区`},{depth:2,id:`复制与验证`,text:`复制与验证`},{depth:2,id:`更新本地副本`,text:`更新本地副本`}],a={group:`使用指南`,title:`接入现有项目`,description:`将 Dracula 源码加入工作区，保留原有的构建脚本和事件循环。`,order:5};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,strong:`strong`,...n(),...e.components};return[t(r,{title:`接入现有项目 · Dracula`,description:`将 Dracula 源码加入工作区，保留原有的构建脚本和事件循环。`}),`
`,t(i.p,{get children(){return[`用 `,t(i.code,{children:`adopt`}),` 将框架源码和应用放在一起。如果希望由 Blood 下载框架，请改用 `,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`Git 依赖`}),`。`]}}),`
`,t(i.h2,{id:`准备工作区`,children:`准备工作区`}),`
`,t(i.p,{get children(){return[`以下示例使用 PowerShell 7 和 Blood 0.0.26。将 `,t(i.code,{children:`MyApp`}),` 和 Dracula 源码目录放在同一级，确认 `,t(i.code,{children:`MyApp`}),` 根目录下有 `,t(i.code,{children:`workspace.blood`}),` 和 `,t(i.code,{children:`package.blood`}),`。`]}}),`
`,t(i.p,{get children(){return[`在 `,t(i.code,{children:`workspace.blood`}),` 中保留已有成员，加入 `,t(i.code,{children:`pkg/dracula`}),`。如果原来只有根包，配置如下。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`Workspace {`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    members: [".", "pkg/dracula"]`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`    toolchain: "0.0.26"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`}`})}})]}})}}),`
`,t(i.p,{get children(){return[`将以下条目合并到 `,t(i.code,{children:`package.blood`}),` 的 `,t(i.code,{children:`deps`}),` 中。已声明的包只需补齐权限，避免重复添加。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`Dep { name: "dracula", allow_ffi: true }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`Dep { name: "ui.app", source: .Blood, allow_ffi: true }`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }`})}})]}})}}),`
`,t(i.h2,{id:`复制与验证`,children:`复制与验证`}),`
`,t(i.p,{get children(){return[`在 `,t(i.strong,{children:`Dracula 根目录`}),` 运行一次以下命令。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return t(i.span,{class:`line`,get children(){return t(i.span,{children:`./dracula.ps1 adopt ../MyApp`})}})}})}}),`
`,t(i.p,{get children(){return[`CLI 会将源码复制到 `,t(i.code,{children:`pkg/dracula`}),`，并把文件哈希值记录在 `,t(i.code,{children:`dracula.lock`}),` 中。如果其中任何一项已存在，命令就会停止。先按原有流程构建原生依赖，再切换到应用目录运行检查。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`Set-Location -LiteralPath ../MyApp`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood pkg lock`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood pkg fetch`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood check --frozen`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood test --engine native --frozen`})}})]}})}}),`
`,t(i.p,{get children(){return[`执行原有的发布构建。检查并一起提交工作区配置、包清单、复制的源码、`,t(i.code,{children:`package.lock`}),` 和 `,t(i.code,{children:`dracula.lock`}),`。`]}}),`
`,t(i.h2,{id:`更新本地副本`,children:`更新本地副本`}),`
`,t(i.p,{children:`将 Dracula 切换到目标版本，再从 Dracula 根目录运行以下命令。`}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return t(i.span,{class:`line`,get children(){return t(i.span,{children:`./dracula.ps1 sync ../MyApp`})}})}})}}),`
`,t(i.p,{get children(){return[`如果 `,t(i.code,{children:`sync`}),` 检测到本地修改，请先比对差异再重试。更新后重新运行上述检查。`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/docs/adoption.md`,children:`完整接入指南（繁体中文）`}),`还介绍了系统托盘菜单、键盘焦点和自定义事件循环的集成方式。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};