import{pn as e,tn as t}from"./quartzdocs-7GWvMsRp.js";import{n,t as r}from"./mdx-head-lGaaixd7.js";var i=[{depth:2,id:`windows-x64`,text:`Windows x64`},{depth:2,id:`搭载-apple-芯片的-mac-和-linux-x64`,text:`搭载 Apple 芯片的 Mac 和 Linux x64`},{depth:2,id:`验证安装`,text:`验证安装`}],a={group:`快速开始`,title:`安装 CLI`,description:`在 Windows x64、搭载 Apple 芯片的 Mac 或 Linux x64 上用 Blood 0.0.30 构建原生 CLI。`,order:2};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,strong:`strong`,...n(),...e.components};return[t(r,{title:`安装 CLI · Dracula`,description:`在 Windows x64、搭载 Apple 芯片的 Mac 或 Linux x64 上用 Blood 0.0.30 构建原生 CLI。`}),`
`,t(i.p,{get children(){return[`安装 Git 和 `,t(i.a,{href:`https://github.com/anomalyco/blood/releases/tag/v0.0.30`,children:`Blood 0.0.30`}),`，并将两者加入 `,t(i.code,{children:`PATH`}),`。以下命令会从 `,t(i.code,{children:`main`}),` 构建 CLI，并安装模板、包和离线文档。请选择新目录，如果指定的目录已存在，安装就会停止。`]}}),`
`,t(i.h2,{id:`windows-x64`,children:`Windows x64`}),`
`,t(i.p,{get children(){return[`安装 Visual Studio Build Tools 的「使用 C++ 的桌面开发」工作负载、Windows SDK，以及包含 Clang 和 `,t(i.code,{children:`lld-link`}),` 的 LLVM。打开 `,t(i.strong,{children:`x64 Native Tools Command Prompt for VS`}),`。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`git clone https://github.com/sinhong2011/dracula.git`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`cd dracula\\cli`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood build dracula_cli.main --release --frozen -o ..\\dracula.exe`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`cd ..`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`.\\dracula.exe install --prefix "%LOCALAPPDATA%\\DraculaCLI"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "PATH=%LOCALAPPDATA%\\DraculaCLI\\bin;%PATH%"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`cd ..`})}})]}})}}),`
`,t(i.p,{get children(){return[`要在新终端使用 `,t(i.code,{children:`dracula`}),`，请在 Windows 设置中将 `,t(i.code,{children:`%LOCALAPPDATA%\\DraculaCLI\\bin`}),` 添加到用户 `,t(i.code,{children:`Path`}),`。`]}}),`
`,t(i.h2,{id:`搭载-apple-芯片的-mac-和-linux-x64`,children:`搭载 Apple 芯片的 Mac 和 Linux x64`}),`
`,t(i.p,{get children(){return[`在 macOS 上，如果尚未安装 Xcode Command Line Tools，请运行 `,t(i.code,{children:`xcode-select --install`}),`。在 Linux 上，请先`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/docs/linux.md`,children:`准备 Clang 19 或更高版本、wgpu-native 和桌面库`}),`。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`git`}),` clone https://github.com/sinhong2011/dracula.git
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` dracula/cli
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` build dracula_cli.main `,t(i.span,{class:`tok-keyword`,children:`--release`}),` `,t(i.span,{class:`tok-keyword`,children:`--frozen`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` ../dracula
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` ..
`,t(i.span,{class:`tok-keyword`,children:`./dracula`}),` install `,t(i.span,{class:`tok-keyword`,children:`--prefix`}),` `,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula"`}),`
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` ..
`,t(i.span,{class:`tok-keyword`,children:`export`}),` PATH=`,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/bin:$PATH"`})]}})}}),`
`,t(i.p,{get children(){return[`把 `,t(i.code,{children:`export`}),` 那一行加入 shell 配置文件，即可在新终端使用 CLI。`]}}),`
`,t(i.h2,{id:`验证安装`,children:`验证安装`}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` doctor
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--lang`}),` zh-Hans
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--skill`})]}})}}),`
`,t(i.p,{get children(){return[`确认 `,t(i.code,{children:`doctor`}),` 找到 Blood 0.0.30。后两行分别显示本地组件索引和供 AI 编程助手使用的项目指南。接下来可以`,t(i.a,{href:`/dracula/guide/zh-hans/first-app`,children:`创建第一个应用`}),`或`,t(i.a,{href:`/dracula/guide/zh-hans/adoption`,children:`接入现有项目`}),`。`]}}),`
`,t(i.p,{get children(){return[`维护 `,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/tag/v0.5.0`,children:`v0.5.0`}),` 的应用时，请参阅该版本的说明。该版 CLI 尚未提供离线文档命令。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};