import{pn as e,tn as t}from"./quartzdocs-DJ9iIIzy.js";import{n,t as r}from"./mdx-head-8Po4aHuv.js";var i=[{depth:2,id:`windows-x64`,text:`Windows x64`},{depth:2,id:`apple-晶片的-mac-與-linux-x64`,text:`Apple 晶片的 Mac 與 Linux x64`},{depth:2,id:`驗證安裝`,text:`驗證安裝`}],a={group:`快速開始`,title:`安裝 CLI`,description:`在 Windows x64、Apple 晶片的 Mac 或 Linux x64 上使用 Blood 0.0.30 建置原生 CLI。`,order:2};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,strong:`strong`,...n(),...e.components};return[t(r,{title:`安裝 CLI · Dracula`,description:`在 Windows x64、Apple 晶片的 Mac 或 Linux x64 上使用 Blood 0.0.30 建置原生 CLI。`}),`
`,t(i.p,{get children(){return[`安裝 Git 和 `,t(i.a,{href:`https://github.com/anomalyco/blood/releases/tag/v0.0.30`,children:`Blood 0.0.30`}),`，並將兩者加入 `,t(i.code,{children:`PATH`}),`。以下指令會從 `,t(i.code,{children:`main`}),` 建置 CLI，並安裝範本、套件和離線文件。請選擇新目錄，若指定的目錄已存在，安裝就會停止。`]}}),`
`,t(i.h2,{id:`windows-x64`,children:`Windows x64`}),`
`,t(i.p,{get children(){return[`安裝 Visual Studio Build Tools 的「使用 C++ 的桌面開發」工作負載、Windows SDK，以及包含 Clang 和 `,t(i.code,{children:`lld-link`}),` 的 LLVM。開啟 `,t(i.strong,{children:`x64 Native Tools Command Prompt for VS`}),`。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`git clone https://github.com/sinhong2011/dracula.git`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`cd dracula\\cli`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`blood build dracula_cli.main --release --frozen -o ..\\dracula.exe`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`cd ..`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`.\\dracula.exe install --prefix "%LOCALAPPDATA%\\DraculaCLI"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "PATH=%LOCALAPPDATA%\\DraculaCLI\\bin;%PATH%"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`cd ..`})}})]}})}}),`
`,t(i.p,{get children(){return[`如要在新終端機使用 `,t(i.code,{children:`dracula`}),`，請在 Windows 設定中將 `,t(i.code,{children:`%LOCALAPPDATA%\\DraculaCLI\\bin`}),` 加入使用者的 `,t(i.code,{children:`Path`}),`。`]}}),`
`,t(i.h2,{id:`apple-晶片的-mac-與-linux-x64`,children:`Apple 晶片的 Mac 與 Linux x64`}),`
`,t(i.p,{get children(){return[`在 macOS 上，若尚未安裝 Xcode Command Line Tools，請執行 `,t(i.code,{children:`xcode-select --install`}),`。在 Linux 上，請先`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/main/docs/linux.md`,children:`準備 Clang 19 以上版本、wgpu-native 和桌面函式庫`}),`。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`git`}),` clone https://github.com/sinhong2011/dracula.git
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` dracula/cli
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` build dracula_cli.main `,t(i.span,{class:`tok-keyword`,children:`--release`}),` `,t(i.span,{class:`tok-keyword`,children:`--frozen`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` ../dracula
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` ..
`,t(i.span,{class:`tok-keyword`,children:`./dracula`}),` install `,t(i.span,{class:`tok-keyword`,children:`--prefix`}),` `,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula"`}),`
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` ..
`,t(i.span,{class:`tok-keyword`,children:`export`}),` PATH=`,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/bin:$PATH"`})]}})}}),`
`,t(i.p,{get children(){return[`將 `,t(i.code,{children:`export`}),` 那行加入 shell 設定檔，即可在新終端機使用 CLI。`]}}),`
`,t(i.h2,{id:`驗證安裝`,children:`驗證安裝`}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` doctor
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--lang`}),` zh-Hant
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--skill`})]}})}}),`
`,t(i.p,{get children(){return[`確認 `,t(i.code,{children:`doctor`}),` 找到 Blood 0.0.30。後兩行分別顯示本機元件索引和給 AI 程式設計助理的專案指引。接著可以`,t(i.a,{href:`/dracula/guide/zh-hant/first-app`,children:`建立第一個應用程式`}),`或`,t(i.a,{href:`/dracula/guide/zh-hant/adoption`,children:`接入現有專案`}),`。`]}}),`
`,t(i.p,{get children(){return[`若要維護 `,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/tag/v0.5.0`,children:`v0.5.0`}),` 的應用程式，請參閱該版本的說明。該版 CLI 尚未提供離線文件指令。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};