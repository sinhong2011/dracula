import{pn as e,tn as t}from"./quartzdocs-DLkbaSfq.js";import{n,t as r}from"./mdx-head-5RcEuoT9.js";var i=[{depth:2,id:`windows-x64`,text:`Windows x64`},{depth:2,id:`搭载-apple-芯片的-mac`,text:`搭载 Apple 芯片的 Mac`},{depth:2,id:`linux-x64`,text:`Linux x64`},{depth:2,id:`验证安装`,text:`验证安装`},{depth:2,id:`从-v060-升级`,text:`从 v0.6.0 升级`}],a={group:`快速开始`,title:`安装 CLI`,description:`在 Windows x64、搭载 Apple 芯片的 Mac 或 Linux x64 上安装 Dracula v0.7.0，并升级 v0.6.0 项目。`,order:2};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,strong:`strong`,...n(),...e.components};return[t(r,{title:`安装 CLI · Dracula`,description:`在 Windows x64、搭载 Apple 芯片的 Mac 或 Linux x64 上安装 Dracula v0.7.0，并升级 v0.6.0 项目。`}),`
`,t(i.p,{get children(){return[`安装 Git 和 `,t(i.a,{href:`https://github.com/anomalyco/blood/releases/tag/v0.0.30`,children:`Blood 0.0.30`}),`，并将两者加入 `,t(i.code,{children:`PATH`}),`。`,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/tag/v0.7.0`,children:`v0.7.0 发行版`}),`包含原生 CLI、14 个模板、包和离线文档。请在空目录中下载，并为 `,t(i.code,{children:`--prefix`}),` 指定尚未创建的安装目录。`]}}),`
`,t(i.h2,{id:`windows-x64`,children:`Windows x64`}),`
`,t(i.p,{get children(){return[`安装 Visual Studio C++ x64 生成工具、Windows SDK，以及包含 Clang 和 `,t(i.code,{children:`lld-link`}),` 的 LLVM。在`,t(i.strong,{children:`命令提示符`}),`中运行以下命令。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "URL=https://github.com/sinhong2011/dracula/releases/download/v0.7.0"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "KIT=dracula-0.7.0-windows-x64.zip"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`curl.exe -fL "%URL%/%KIT%" -o "%KIT%"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`curl.exe -fL "%URL%/%KIT%.sha256" -o "%KIT%.sha256"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`certutil -hashfile "%KIT%" SHA256`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`type "%KIT%.sha256"`})}})]}})}}),`
`,t(i.p,{get children(){return[`如果 `,t(i.code,{children:`curl.exe`}),` 下载失败，可以用浏览器将 `,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip`,children:`Windows 压缩包`}),`和`,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip.sha256`,children:`校验文件`}),`保存到同一个文件夹。在该文件夹中运行上面的 `,t(i.code,{children:`set "KIT=dracula-0.7.0-windows-x64.zip"`}),`、`,t(i.code,{children:`certutil`}),` 和 `,t(i.code,{children:`type`}),` 三行命令。`]}}),`
`,t(i.p,{get children(){return[`对比 `,t(i.code,{children:`certutil`}),` 输出的 64 位十六进制数字和校验文件的第一列。如果下载失败或两者不同，请停止安装。确认一致后，在同一窗口中继续。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`tar.exe -xf "%KIT%"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula\\bin\\dracula.exe install --prefix "%LOCALAPPDATA%\\DraculaCLI\\0.7.0"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "PATH=%LOCALAPPDATA%\\DraculaCLI\\0.7.0\\bin;%PATH%"`})}})]}})}}),`
`,t(i.p,{get children(){return[`若要在新终端中使用 CLI，请在 Windows 设置中将 `,t(i.code,{children:`%LOCALAPPDATA%\\DraculaCLI\\0.7.0\\bin`}),` 放在用户 `,t(i.code,{children:`Path`}),` 的最前面。`]}}),`
`,t(i.h2,{id:`搭载-apple-芯片的-mac`,children:`搭载 Apple 芯片的 Mac`}),`
`,t(i.p,{get children(){return[`如果尚未安装 Xcode Command Line Tools，请运行 `,t(i.code,{children:`xcode-select --install`}),`。校验失败时，以下命令会在解压前停止。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`url`}),`=https://github.com/sinhong2011/dracula/releases/download/v0.7.0
`,t(i.span,{class:`tok-keyword`,children:`kit`}),`=dracula-0.7.0-macos-arm64.tar.gz
`,t(i.span,{class:`tok-keyword`,children:`curl`}),` `,t(i.span,{class:`tok-keyword`,children:`-fL`}),` `,t(i.span,{class:`tok-string`,children:`"$url/$kit"`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` `,t(i.span,{class:`tok-string`,children:`"$kit"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`curl`}),` `,t(i.span,{class:`tok-keyword`,children:`-fL`}),` `,t(i.span,{class:`tok-string`,children:`"$url/$kit.sha256"`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` `,t(i.span,{class:`tok-string`,children:`"$kit.sha256"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`shasum`}),` `,t(i.span,{class:`tok-keyword`,children:`-a`}),` 256 `,t(i.span,{class:`tok-keyword`,children:`-c`}),` `,t(i.span,{class:`tok-string`,children:`"$kit.sha256"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`tar`}),` `,t(i.span,{class:`tok-keyword`,children:`-xzf`}),` `,t(i.span,{class:`tok-string`,children:`"$kit"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`./dracula`}),`/bin/dracula install `,t(i.span,{class:`tok-keyword`,children:`--prefix`}),` `,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/0.7.0"`})]}})}}),`
`,t(i.h2,{id:`linux-x64`,children:`Linux x64`}),`
`,t(i.p,{get children(){return[`先`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/linux.md`,children:`准备 Clang 19 或更高版本、wgpu-native 29 和桌面库`}),`，然后从指定版本的源码构建。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`git`}),` clone `,t(i.span,{class:`tok-keyword`,children:`--branch`}),` v0.7.0 `,t(i.span,{class:`tok-keyword`,children:`--depth`}),` 1 https://github.com/sinhong2011/dracula.git
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` dracula/cli
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` build dracula_cli.main `,t(i.span,{class:`tok-keyword`,children:`--release`}),` `,t(i.span,{class:`tok-keyword`,children:`--frozen`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` ../dracula
`,t(i.span,{class:`tok-keyword`,children:`..`}),`/dracula install `,t(i.span,{class:`tok-keyword`,children:`--prefix`}),` `,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/0.7.0"`}),`
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` ../..`]}})}}),`
`,t(i.h2,{id:`验证安装`,children:`验证安装`}),`
`,t(i.p,{children:`在 macOS 和 Linux 上，先在当前终端运行以下命令。也可以将它添加到 shell 配置文件中，让新终端沿用。`}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`export`}),` PATH=`,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/0.7.0/bin:$PATH"`})]}})}}),`
`,t(i.p,{get children(){return[`所有平台都请确认 CLI 显示 `,t(i.code,{children:`Dracula 0.7.0`}),`，且 `,t(i.code,{children:`doctor`}),` 找到 Blood 0.0.30。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` `,t(i.span,{class:`tok-keyword`,children:`--version`}),`
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` doctor
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--lang`}),` zh-Hans
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--skill`})]}})}}),`
`,t(i.p,{get children(){return[`最后两行分别显示本地组件索引和 Dracula Skill。接下来可以`,t(i.a,{href:`/dracula/guide/zh-hans/first-app`,children:`创建第一个应用`}),`或`,t(i.a,{href:`/dracula/guide/zh-hans/adoption`,children:`接入现有项目`}),`。`]}}),`
`,t(i.h2,{id:`从-v060-升级`,children:`从 v0.6.0 升级`}),`
`,t(i.p,{get children(){return[`按上面的步骤将新旧版本安装在不同目录。在 Windows 运行 `,t(i.code,{children:`where dracula`}),`，在 macOS 或 Linux 运行 `,t(i.code,{children:`command -v dracula`}),`，确认使用的是新版。项目通过测试前，请保留旧工具包。如需回退，请还原 `,t(i.code,{children:`PATH`}),`、项目版本和 Blood 工具链。`]}}),`
`,t(i.p,{get children(){return[`先保存项目更改。采用 `,t(i.a,{href:`/dracula/guide/zh-hans/package`,children:`Git 依赖`}),`的项目请更新 Git 标签。如果项目有 `,t(i.code,{children:`dracula.lock`}),`，请在 `,t(i.code,{children:`workspace.blood`}),` 中将 `,t(i.code,{children:`toolchain`}),` 设为 `,t(i.code,{children:`"0.0.30"`}),`，然后在工作区根目录运行以下命令。`,t(i.code,{children:`dracula update`}),` 会从当前 CLI 复制包。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` update
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg update
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg fetch
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` skills install
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` check
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` test`]}})}}),`
`,t(i.p,{get children(){return[`如果命令提示文件已修改或丢失，请先停止并手动合并更改。检查 `,t(i.code,{children:`package.lock`}),` 中其他依赖的版本变化。`,t(i.code,{children:`skills install`}),` 会保留现有指引。详见`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/blood-0.0.30.md`,children:`迁移指南`}),`。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};