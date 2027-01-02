import{pn as e,tn as t}from"./quartzdocs-DzRDkJSE.js";import{n,t as r}from"./mdx-head-CPBhXcrN.js";var i=[{depth:2,id:`windows-x64`,text:`Windows x64`},{depth:2,id:`apple-晶片的-mac`,text:`Apple 晶片的 Mac`},{depth:2,id:`linux-x64`,text:`Linux x64`},{depth:2,id:`驗證安裝`,text:`驗證安裝`},{depth:2,id:`從-v050-升級`,text:`從 v0.5.0 升級`}],a={group:`快速開始`,title:`安裝 CLI`,description:`在 Windows x64、Apple 晶片的 Mac 或 Linux x64 上安裝 Dracula v0.6.0，並升級 v0.5.0 專案。`,order:2};function o(e){let i={a:`a`,code:`code`,h2:`h2`,p:`p`,pre:`pre`,span:`span`,strong:`strong`,...n(),...e.components};return[t(r,{title:`安裝 CLI · Dracula`,description:`在 Windows x64、Apple 晶片的 Mac 或 Linux x64 上安裝 Dracula v0.6.0，並升級 v0.5.0 專案。`}),`
`,t(i.p,{get children(){return[`安裝 Git 和 `,t(i.a,{href:`https://github.com/anomalyco/blood/releases/tag/v0.0.30`,children:`Blood 0.0.30`}),`，並將兩者加入 `,t(i.code,{children:`PATH`}),`。`,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/tag/v0.6.0`,children:`v0.6.0 發行版`}),`包含原生 CLI、14 個範本、套件和離線文件。請在空目錄中下載，並為 `,t(i.code,{children:`--prefix`}),` 指定尚未建立的安裝目錄。`]}}),`
`,t(i.h2,{id:`windows-x64`,children:`Windows x64`}),`
`,t(i.p,{get children(){return[`安裝 Visual Studio C++ x64 建置工具、Windows SDK，以及包含 Clang 和 `,t(i.code,{children:`lld-link`}),` 的 LLVM。在`,t(i.strong,{children:`命令提示字元`}),`中執行以下指令。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "URL=https://github.com/sinhong2011/dracula/releases/download/v0.6.0"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "KIT=dracula-0.6.0-windows-x64.zip"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`curl.exe -fL "%URL%/%KIT%" -o "%KIT%"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`curl.exe -fL "%URL%/%KIT%.sha256" -o "%KIT%.sha256"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`certutil -hashfile "%KIT%" SHA256`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`type "%KIT%.sha256"`})}})]}})}}),`
`,t(i.p,{get children(){return[`若 `,t(i.code,{children:`curl.exe`}),` 下載失敗，可用瀏覽器將 `,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/download/v0.6.0/dracula-0.6.0-windows-x64.zip`,children:`Windows 壓縮檔`}),`和`,t(i.a,{href:`https://github.com/sinhong2011/dracula/releases/download/v0.6.0/dracula-0.6.0-windows-x64.zip.sha256`,children:`校驗檔`}),`存入同一個資料夾。在該資料夾執行上方的 `,t(i.code,{children:`set "KIT=dracula-0.6.0-windows-x64.zip"`}),`、`,t(i.code,{children:`certutil`}),` 和 `,t(i.code,{children:`type`}),` 三行指令。`]}}),`
`,t(i.p,{get children(){return[`比對 `,t(i.code,{children:`certutil`}),` 輸出的 64 位十六進位數字和校驗檔的第一欄。若下載失敗或兩者不同，請停止安裝。確認一致後，在同一個視窗繼續。`]}}),`
`,t(i.pre,{class:`shiki shiki-themes github-light github-dark`,style:{"--shiki-light":`#24292e`,"--shiki-dark":`#e1e4e8`,"--shiki-light-bg":`#fff`,"--shiki-dark-bg":`#24292e`},tabindex:`0`,get children(){return t(i.code,{get children(){return[t(i.span,{class:`line`,get children(){return t(i.span,{children:`tar.exe -xf "%KIT%"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`dracula\\bin\\dracula.exe install --prefix "%LOCALAPPDATA%\\DraculaCLI\\0.6.0"`})}}),`
`,t(i.span,{class:`line`,get children(){return t(i.span,{children:`set "PATH=%LOCALAPPDATA%\\DraculaCLI\\0.6.0\\bin;%PATH%"`})}})]}})}}),`
`,t(i.p,{get children(){return[`若要在新終端機使用 CLI，請在 Windows 設定中將 `,t(i.code,{children:`%LOCALAPPDATA%\\DraculaCLI\\0.6.0\\bin`}),` 放在使用者 `,t(i.code,{children:`Path`}),` 的最前面。`]}}),`
`,t(i.h2,{id:`apple-晶片的-mac`,children:`Apple 晶片的 Mac`}),`
`,t(i.p,{get children(){return[`若尚未安裝 Xcode Command Line Tools，請執行 `,t(i.code,{children:`xcode-select --install`}),`。若校驗失敗，以下指令會在解壓縮前停止。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`url`}),`=https://github.com/sinhong2011/dracula/releases/download/v0.6.0
`,t(i.span,{class:`tok-keyword`,children:`kit`}),`=dracula-0.6.0-macos-arm64.tar.gz
`,t(i.span,{class:`tok-keyword`,children:`curl`}),` `,t(i.span,{class:`tok-keyword`,children:`-fL`}),` `,t(i.span,{class:`tok-string`,children:`"$url/$kit"`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` `,t(i.span,{class:`tok-string`,children:`"$kit"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`curl`}),` `,t(i.span,{class:`tok-keyword`,children:`-fL`}),` `,t(i.span,{class:`tok-string`,children:`"$url/$kit.sha256"`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` `,t(i.span,{class:`tok-string`,children:`"$kit.sha256"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`shasum`}),` `,t(i.span,{class:`tok-keyword`,children:`-a`}),` 256 `,t(i.span,{class:`tok-keyword`,children:`-c`}),` `,t(i.span,{class:`tok-string`,children:`"$kit.sha256"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`tar`}),` `,t(i.span,{class:`tok-keyword`,children:`-xzf`}),` `,t(i.span,{class:`tok-string`,children:`"$kit"`}),` &&
`,t(i.span,{class:`tok-keyword`,children:`./dracula`}),`/bin/dracula install `,t(i.span,{class:`tok-keyword`,children:`--prefix`}),` `,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/0.6.0"`})]}})}}),`
`,t(i.h2,{id:`linux-x64`,children:`Linux x64`}),`
`,t(i.p,{get children(){return[`先`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/linux.md`,children:`準備 Clang 19 以上版本、wgpu-native 29 和桌面函式庫`}),`，再從指定版本的原始碼建置。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`git`}),` clone `,t(i.span,{class:`tok-keyword`,children:`--branch`}),` v0.6.0 `,t(i.span,{class:`tok-keyword`,children:`--depth`}),` 1 https://github.com/sinhong2011/dracula.git
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` dracula/cli
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` build dracula_cli.main `,t(i.span,{class:`tok-keyword`,children:`--release`}),` `,t(i.span,{class:`tok-keyword`,children:`--frozen`}),` `,t(i.span,{class:`tok-keyword`,children:`-o`}),` ../dracula
`,t(i.span,{class:`tok-keyword`,children:`..`}),`/dracula install `,t(i.span,{class:`tok-keyword`,children:`--prefix`}),` `,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/0.6.0"`}),`
`,t(i.span,{class:`tok-keyword`,children:`cd`}),` ../..`]}})}}),`
`,t(i.h2,{id:`驗證安裝`,children:`驗證安裝`}),`
`,t(i.p,{children:`在 macOS 和 Linux 上，先在目前的終端機執行以下指令。也可以將它加入 shell 設定檔，讓新終端機沿用。`}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`export`}),` PATH=`,t(i.span,{class:`tok-string`,children:`"$HOME/.local/opt/dracula/0.6.0/bin:$PATH"`})]}})}}),`
`,t(i.p,{get children(){return[`所有平台都請確認 CLI 顯示 `,t(i.code,{children:`Dracula 0.6.0`}),`，且 `,t(i.code,{children:`doctor`}),` 找到 Blood 0.0.30。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` `,t(i.span,{class:`tok-keyword`,children:`--version`}),`
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` doctor
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--lang`}),` zh-Hant
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` docs `,t(i.span,{class:`tok-keyword`,children:`--skill`})]}})}}),`
`,t(i.p,{get children(){return[`最後兩行分別顯示本機元件索引和 Dracula Skill。接著可以`,t(i.a,{href:`/dracula/guide/zh-hant/first-app`,children:`建立第一個應用程式`}),`或`,t(i.a,{href:`/dracula/guide/zh-hant/adoption`,children:`接入現有專案`}),`。`]}}),`
`,t(i.h2,{id:`從-v050-升級`,children:`從 v0.5.0 升級`}),`
`,t(i.p,{get children(){return[`依照上方步驟將新舊版本安裝在不同目錄。在 Windows 執行 `,t(i.code,{children:`where dracula`}),`，在 macOS 或 Linux 執行 `,t(i.code,{children:`command -v dracula`}),`，確認使用的是新版。專案通過測試前，請保留舊工具包。如需回復，請還原 `,t(i.code,{children:`PATH`}),`、專案版本和 Blood 工具鏈。`]}}),`
`,t(i.p,{get children(){return[`先儲存專案變更。採用 `,t(i.a,{href:`/dracula/guide/zh-hant/package`,children:`Git 依賴`}),`的專案請更新 Git 標籤。若專案有 `,t(i.code,{children:`dracula.lock`}),`，請將 `,t(i.code,{children:`workspace.blood`}),` 中的 `,t(i.code,{children:`toolchain`}),` 設為 `,t(i.code,{children:`"0.0.30"`}),`，再於工作區根目錄執行以下指令。`,t(i.code,{children:`dracula update`}),` 會從目前的 CLI 複製套件。`]}}),`
`,t(i.pre,{class:`shiki`,tabindex:`0`,"data-language":`sh`,get children(){return t(i.code,{class:`language-sh`,get children(){return[t(i.span,{class:`tok-keyword`,children:`dracula`}),` update
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg update
`,t(i.span,{class:`tok-keyword`,children:`blood`}),` pkg fetch
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` skills install
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` check
`,t(i.span,{class:`tok-keyword`,children:`dracula`}),` test`]}})}}),`
`,t(i.p,{get children(){return[`若指令提示檔案已修改或遺失，請先停止並手動合併變更。檢查 `,t(i.code,{children:`package.lock`}),` 中其他依賴的版本變化。`,t(i.code,{children:`skills install`}),` 會保留現有指引。詳見`,t(i.a,{href:`https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/blood-0.0.30.md`,children:`遷移指南`}),`。`]}})]}function s(r={}){let{wrapper:i}={...n(),...r.components};return i?t(i,e(r,{get children(){return t(o,r)}})):o(r)}export{s as default,a as frontmatter,i as toc};