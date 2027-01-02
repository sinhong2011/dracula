<h1 align="center">Dracula</h1>

<p align="center">用 <a href="https://github.com/anomalyco/blood">Blood</a> 開發 Windows、macOS 和 Linux 原生桌面應用程式。</p>
<p align="center"><a href="README.md">English</a> · <strong>繁體中文</strong> · <a href="README.zh-Hans.md">简体中文</a></p>

<p align="center">
  <a href="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml?query=branch%3Amain"><strong>Blood 0.0.30 相容性驗證</strong></a> ·
  <a href="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml?query=branch%3Amain"><img src="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml/badge.svg?branch=main&amp;event=push" alt="Blood 0.0.30 在 Windows x64 與 macOS arm64 的檢查和原生測試"></a>
  <a href="https://github.com/sinhong2011/dracula/actions/workflows/linux.yml?query=branch%3Amain"><img src="https://github.com/sinhong2011/dracula/actions/workflows/linux.yml/badge.svg?branch=main&amp;event=push" alt="Blood 0.0.30 on Linux x64"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/starter-zh-Hant-dark.png">
    <img src="docs/images/starter-zh-Hant-light.png" width="780" alt="Dracula 待辦清單範例，包含語言切換與深淺色主題">
  </picture>
</p>

Dracula 負責管理視窗、文字輸入、轉場與剪貼簿回饋。你可以把應用程式的狀態放進 `Model`，用 Blood 的 `ui.View` 畫出介面，再由 `update` 處理操作。從[待辦清單](examples/starter/main.blood)就能看到這三者如何配合。

[文件網站](https://sinhong2011.github.io/dracula/guide/zh-hant/) · [應用案例](https://sinhong2011.github.io/dracula/guide/zh-hant/showcase/) · [線上示範](https://sinhong2011.github.io/dracula/live/) · [下載版本](https://github.com/sinhong2011/dracula/releases/tag/v0.7.0) · [直接安裝 Blood 套件](docs/package.md) · [CLI 指令](CLI-HELP.txt)

**[試用 65 個 WebAssembly 範例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant)**，支援繁中、簡中和英文。可以用鍵盤[排序資料表格](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#data-grid)、[設定提醒時間](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#time-picker)或[切換分頁標籤](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant#tabs)。每個範例都附有可複製的 Blood 程式碼、API 參數說明與原始碼連結。

使用 AI 程式助理時，可以分享[繁體中文文件索引](https://sinhong2011.github.io/dracula/llms.zh-Hant.txt)或[英文完整指南](https://sinhong2011.github.io/dracula/llms-full.txt)。在元件頁點選「複製給 AI」可取得目前語言的說明與程式碼，也能直接讀取[繁中 Markdown 範例](https://sinhong2011.github.io/dracula/reference/zh-Hant/search-field.md)。[三語 JSON 目錄](https://sinhong2011.github.io/dracula/gallery/catalog.json)提供函式簽名、版本資訊和各語言的文件網址。

也可以下載 [Windows x64](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/gallery-0.1.0-windows-x64.zip) 或 [macOS arm64](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/gallery-0.1.0-macos-arm64.zip) 原生版元件庫，免裝編譯器即可試用。

[試用對話中的生成式介面](https://sinhong2011.github.io/dracula/replies/?lang=zh-Hant) · 可在同一則回覆內嵌 HTML 圖表，並以 OpenUI Lang 或 ChatKit JSON 產生原生控制項。參閱[接入指南](docs/genui.md)和[桌面範例](examples/hybrid)。

## 在 Blood UI 混用原生控制項

[Daybook](examples/daybook/main.blood) 用同一份 Blood 模型管理月曆、工作清單和浮層。打開「全部項目」選單，再點月曆上的其他日期。選單會關閉，原本選取的日期維持不變。

| Windows 11 · WinUI 3 | macOS · M1 Pro 上的 Liquid Glass |
| --- | --- |
| [![Blood 篩選選單展開在 WinUI 側邊欄與月曆上方](docs/images/daybook-winui-menu.png)](docs/images/daybook-winui-menu.png) | [![Blood 行程摘要蓋在玻璃側邊欄上，AppKit 工具列變暗](docs/images/daybook-mac-popover.png)](docs/images/daybook-mac-popover.png) |

Dracula v0.7.0 已收錄 Daybook。搭配 Blood 0.0.30，執行 `dracula run --example daybook` 即可體驗。[桌面服務指南](https://sinhong2011.github.io/dracula/guide/zh-hant/desktop-services/)涵蓋單一實例、深連結、檔案關聯、系統憑證、權限管理、HTTP 和 WebSocket。

```sh
dracula add activation
dracula add system
dracula add net
```

- **Windows 11 x64** · 安裝 Windows App Runtime 1.8，並[一起建置轉接器與應用程式](sdk/winui/BUILD.md)。勾選 **WinUI 3** 即可使用原生導覽列、月曆、按鈕和行程列。未安裝轉接器時會沿用 Blood 元件。
- **macOS** · 可分別切換 [AppKit 工具列與玻璃材質](docs/native-glass.md)。macOS 26 使用 Liquid Glass，舊版使用 Vibrancy。

[跟著 Daybook 實作](https://sinhong2011.github.io/dracula/guide/zh-hant/daybook/) · [WinUI 事件](docs/native-winui.md) · [主題](docs/themes.md) · [五種文字樣式](docs/typography.md) · [行程規劃](docs/planner.md) · [對話與審批](docs/conversation.md)

## 安裝 CLI

[Dracula v0.7.0](https://github.com/sinhong2011/dracula/releases/tag/v0.7.0) 提供 Windows x64 和 Apple 晶片 Mac 的原生 CLI。Linux x64 可從原始碼建置。開發應用程式前，請將 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) 和 Git 加入 PATH。無須安裝 PowerShell 或 Go。

| 平台 | 原生建置工具 |
| --- | --- |
| Windows x64 | Visual Studio C++ x64 Build Tools、Windows SDK、LLVM Clang 與 `lld-link` |
| macOS (Apple silicon) | Xcode Command Line Tools |
| [Linux x64](docs/linux.md) | Clang 19+、wgpu-native 29、Vulkan 與桌面開發函式庫 |

請在新的空白資料夾下載，並為 `--prefix` 指定尚未存在的目錄。下列指令會在目前的終端機優先使用 v0.7.0。要永久生效，請將安裝後的 `bin` 目錄加到使用者 PATH 或 shell 設定檔的搜尋路徑前端。

### Windows x64 · 命令提示字元

```bat
set "BASE=https://github.com/sinhong2011/dracula/releases/download/v0.7.0"
set "KIT=dracula-0.7.0-windows-x64.zip"
curl.exe -fLO "%BASE%/%KIT%"
curl.exe -fLO "%BASE%/%KIT%.sha256"
certutil -hashfile "%KIT%" SHA256
type "%KIT%.sha256"
```

若 `curl.exe` 下載失敗，可用瀏覽器將 [Windows 壓縮檔](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip)和[校驗檔](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip.sha256)存入同一個資料夾。在該資料夾執行上方的 `set "KIT=dracula-0.7.0-windows-x64.zip"`、`certutil` 和 `type` 三行指令。

請對照 `certutil` 印出的 64 位 SHA-256 雜湊值和校驗檔的第一欄。**確認完全相符後才執行下一步。**

```bat
tar.exe -xf "%KIT%" && dracula\bin\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI\0.7.0"
set "PATH=%LOCALAPPDATA%\DraculaCLI\0.7.0\bin;%PATH%"
dracula --version
```

### macOS · Apple 晶片

下列指令會先驗證校驗碼，再解壓縮。安裝成功後會顯示 `Dracula 0.7.0`。

```sh
base=https://github.com/sinhong2011/dracula/releases/download/v0.7.0
kit=dracula-0.7.0-macos-arm64.tar.gz
curl -fLO "$base/$kit" &&
curl -fLO "$base/$kit.sha256" &&
shasum -a 256 -c "$kit.sha256" &&
tar -xzf "$kit" &&
./dracula/bin/dracula install --prefix "$HOME/.local/opt/dracula/0.7.0" &&
export PATH="$HOME/.local/opt/dracula/0.7.0/bin:$PATH" &&
dracula --version
```

### Linux x64 · 從原始碼建置

請先依照 [Linux 指南](docs/linux.md)準備開發環境。其他平台可參閱[原始碼建置指南](docs/blood-0.0.30.md)。

```sh
git clone --branch v0.7.0 --depth 1 https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
../dracula install --prefix "$HOME/.local/opt/dracula/0.7.0"
export PATH="$HOME/.local/opt/dracula/0.7.0/bin:$PATH"
cd ../..
```

## 從 v0.6.0 升級

依照上方步驟將 v0.7.0 安裝到新目錄，保留舊版。用 `dracula --version` 和 `dracula doctor` 確認目前使用的 CLI 和編譯器，等應用程式測試通過再移除舊版。

若專案有 `dracula.lock`，請先提交或備份修改，並在 `workspace.blood` 設定 `toolchain: "0.0.30"`。接著在專案根目錄執行以下指令。`dracula update` 只同步專案的框架套件，CLI 本身會維持已安裝的版本。

```sh
dracula update
blood pkg update
blood pkg fetch
dracula skills install
dracula check
dracula test
```

提交前請檢查 `dracula.lock` 與 `package.lock` 的變更。若曾直接修改框架套件，請先整合這些修改再同步。透過 Git 引入套件的專案請參閱[套件指南](docs/package.md)。

## 建立第一個應用程式

```sh
dracula doctor
dracula new MyNotes --template minimal
cd MyNotes
dracula dev
```

請選擇尚未存在的目錄。修改 `app/main.blood` 後存檔，建置成功會自動重啟應用程式，失敗則保留上次的視窗。已有快取時可加 `--offline` 略過下載。

每個新專案都包含 [Dracula Skill](.agents/skills/dracula/SKILL.md) 與 `llms.txt`。在既有 Blood 專案中執行 `dracula skills install` 可補上缺少的檔案，並保留本機修改。用 `dracula docs --skill` 查看指引，或用 `dracula docs --lang zh-Hant` 閱讀繁中索引。

用 `--template` 選擇[範本](https://sinhong2011.github.io/dracula/#templates)，預設為 `starter`。加上 `--run` 就能在建立後直接執行。

[minimal](examples/minimal/main.blood) · [starter](examples/starter/main.blood) · [sidebar](examples/sidebar/main.blood) · [dashboard](examples/dashboard/main.blood) · [multi-window](examples/multi_window/main.blood) · [tray](examples/traydemo/main.blood)

執行 `dracula new Replies --template hybrid --run`，就能在同一則回覆中顯示[停用腳本的 HTML 圖表和原生控制項](docs/genui.md#run-the-example)。按下 **Compare with last week**，即可從每日統計切換至兩週比較。Linux 使用者請先[安裝 WebKitGTK](docs/linux.md#run-webui-in-a-gtk-window)。

用 `--template bridge` 建立[原生視窗與互動式 WebView](docs/bridge.md)。[計數器範例](examples/bridge/main.blood)示範內建網頁呼叫 Blood，以及原生按鈕將狀態傳回網頁。按下 **Auto +5** 再按 **Stop**，即可試用[可取消的串流](docs/bridge.md#stream-records-and-cancel-work)。AI 回覆繼續使用停用腳本的預覽。

想用 [TypeScript 開發介面](docs/typescript.md)，請先安裝 Node.js 20+，再執行 `dracula new Desk --template typescript --run`。[入口模組](examples/bridge/typescript/web/main.ts)會載入 CSS，並透過產生的型別綁定呼叫 Blood。用 `dracula dev` 修改匯入的檔案即可即時更新畫面。

用 `--template services` 建立[檔案監看範例](docs/services.md)。原生視窗和網頁同步顯示檔案變更次數，只有原生程式能指定路徑及操作系統匣。

用 `dracula new Notes --template sqlite --run` 建立[本機筆記](docs/sqlite.md)。在原生輸入框儲存筆記，從 WebView 封存，重開應用程式後再還原。

用 `--template extensions` 建立[內建字數統計工具的編輯器](docs/extensions.md)。試著移除工具、修改草稿，再載入已簽署的版本，整個過程都不必重啟。

用 `--template embed` [把兩個 Blood 視圖放進既有視窗](docs/embedding.md)。Win32、AppKit 或 GTK 4 宿主可以調整視圖大小、分別切換主題，並在原生工具列顯示兩邊的合計。

[系統字型指南](docs/system-fonts.md)示範如何讓每個視圖各自切換英文、繁中和簡中。在 Windows 上，繁中優先使用微軟正黑體 UI，簡中優先使用微軟雅黑 UI。

用 `--template updates` 建立[原生更新視窗](docs/update-client.md)，顯示已簽章的更新說明，讓使用者略過版本或稍後再提醒。可在[本機測試升級與啟動失敗後自動回復舊版](docs/updates.md#try-it-without-publishing)。

請將 `dracula.lock` 與 `package.lock` 納入版本控制。已有 Blood 專案請參考[接入指南](docs/adoption.md)。

<details>
<summary>從原始碼執行待辦清單範例</summary>

請在 [v0.7.0 原始碼](https://github.com/sinhong2011/dracula/tree/v0.7.0)根目錄執行以下指令。

```sh
dracula doctor
dracula fetch
dracula run
```

試著輸入一筆待辦事項，先別按 Enter，直接在側欄切換到 **EN** 或 **简体**。介面與內建範例會跟著切換語言，輸入中的草稿會保留原文。關閉範例後，這次新增的資料就會清除。

</details>

## 瀏覽元件與打包

![Dracula Gallery](docs/images/gallery.png)

| 指令 | 功能 |
| --- | --- |
| `dracula gallery` | 開啟[元件庫](examples/gallery)，試用元件並複製範例。 |
| `dracula add i18n` | 在 `app/translations.blood` 建立翻譯函式與測試。 |
| `dracula add web` | 在受管理的專案加入 `dracula.web` 套件。 |
| `dracula add watch` | 加入[檔案監看服務](docs/services.md)，追蹤原生程式指定的本機檔案。 |
| `dracula add sqlite` | 加入 [SQLite](docs/sqlite.md) 查詢與交易功能，純原生程式也能使用。 |
| `dracula extensions pack` | 為受信任的 WebView [簽署執行期擴充套件](docs/extensions.md#sign-your-own-tool)。 |
| `dracula embed [--release]` | 為 Windows x64、Apple 晶片 Mac 或 Linux x64 建置[動態函式庫與 C SDK](docs/embedding.md)。 |
| `dracula bindings [--check]` | 從 Blood 資料結構和公開方法、事件清單產生 [Blood 分派程式與 TypeScript 用戶端](docs/bridge.md#share-types-between-blood-and-typescript)，或檢查兩端是否同步。 |
| `dracula assets [--check]` | 將 [HTML、CSS、腳本和圖片](docs/bridge.md#bundle-web-files)嵌入程式供離線使用。在 bridge 範本中使用 `dracula dev` 可熱更新頁面並保留原生狀態。 |
| `dracula add tray` | 安裝 Windows 系統匣與 macOS 選單列套件，依[範例](examples/traydemo/main.blood)接上事件迴圈。 |
| `dracula update` | 從已安裝的 CLI 同步框架套件。升級 CLI 請重新執行新版安裝程式。 |
| `dracula package` | 在 `dist/` 產生 ZIP 或 Linux tar.gz 與 SHA-256 校驗碼。 |
| `dracula package --installer` | 另建 [Windows 個人安裝程式或 macOS 磁碟映像](docs/signing.md#build-an-installer)，Linux 可建置 [Debian 安裝包](docs/linux.md#package-and-install)。 |
| `dracula package --updates` | 打包應用程式更新工具，產生[簽署過的版本清單](docs/updates.md)。 |
| `dracula package --sign` | 使用自己的憑證[簽署應用程式與安裝包](docs/signing.md)。macOS 加上 `--notarize` 會上傳給 Apple 公證。 |

打包內容包含執行檔與 Dracula 授權。Windows 版未簽署，macOS 的 `.app` 使用臨時簽章。額外資源、正式簽章與公證由發行者處理。

## 用 Blood 寫一個視窗

按下「加一」會送出 `Msg.Add`。收到訊息後，`update` 將計數加一，下一次繪製畫面時就會顯示新數字。

```blood
namespace app

@derive(Copy) enum Msg { Add }
@derive(Copy) struct Model { count: u64 = 0 }

fn draw(app: dracula.App<Model>, mut v: ui.View<Msg>) {
    let p = dracula.palette(app.dark)
    let bg = v.style(ui.Style { bg: .Some(p.canvas) })
    v.col("root", ui.Box { h: .Fill, gap: 12.0, pad: ui.Insets.all(24.0), style: bg }) { mut v =>
        dracula.label(mut v, p, "count", "計數 ${app.state.count}", .Title)
        dracula.action(mut v, p, "add", "加一", .Primary, Msg.Add)
    }
}

fn update(mut app: dracula.App<Model>, move msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg { .Add => app.state.count += 1 }
}

pub fn main() -> u8 {
    provide { ui.WindowHost } {
        dracula.run(dracula.Window { title: "Counter", width: 640.0, height: 420.0 },
            dracula.App.new(Model {}), draw, update)
    }
}
```

想試跑計數器，可以用上面的程式碼取代新專案的 `app/main.blood`，並一併改寫 `app/main_tests.blood` 中針對待辦清單的測試。

## 應用案例

[MimoTrip](https://sinhong2011.github.io/dracula/guide/zh-hant/showcase/#mimotrip) 在 Windows、macOS 和 Linux 上用 Dracula 繪製流量圖、處理請求清單分頁，Rust 引擎負責分流。

[AshlarDisplay](https://sinhong2011.github.io/dracula/guide/zh-hant/showcase/#ashlardisplay) 使用 Dracula 的亮度與音量滑桿、轉場和視窗與系統匣共用的三語翻譯。Windows 常駐程式負責控制硬體。[下載 v0.7.5](https://github.com/sinhong2011/ashlardisplay/releases/tag/v0.7.5)。

## 依功能找範例

| 需求 | 參考實作 |
| --- | --- |
| 文字輸入、鍵盤操作與主題切換 | [待辦清單](examples/starter/main.blood) · [互動測試](examples/starter/main_tests.blood) |
| 主視窗搭配浮動面板 | [多視窗範例](pkg/dracula/windows_tests.blood) |
| 自訂原生事件迴圈與處理順序 | [Pump](pkg/dracula/pump.blood) · [事件測試](pkg/dracula/pump_tests.blood) |
| 轉場、滑桿與圖表 | [動效](pkg/dracula/motion.blood) · [控制項](pkg/dracula/adjust.blood) · [圖表](pkg/dracula/charts.blood) |
| 繁中、簡中與英文介面 | [語系與格式化](pkg/dracula/i18n.blood) · [翻譯測試](pkg/dracula/i18n_tests.blood) |
| Windows 系統匣與 macOS 選單列的多語選單 | [系統匣範例](examples/traydemo/main.blood) · 在框架根目錄執行 `dracula run --tray` |

## 建置與分析

以下指令都可以在框架根目錄或新專案中執行。

| 指令 | 用途 |
| --- | --- |
| `dracula build --release` | 將最佳化的執行檔輸出至 `dist/`。 |
| `dracula build --watch --profile` | 存檔後自動建置，顯示編譯耗時與快取命中次數。要使用新版執行檔，請自行重啟程式。 |
| `dracula cache stats` | 分別顯示工作區與共用快取的空間用量。 |
| `dracula cache clean --dry-run` | 預估目前工作區可釋放的空間。 |
| `dracula ui-review capture` | [擷取桌面視窗、系統選單、離屏畫面與 WebUI，並檢查動效](docs/ui-review.md)（英文指南）。 |
| `dracula ui-review interact` | 在 Windows 與 macOS [驗證 Tray 應用程式能隱藏、還原視窗並正常離開](docs/ui-review.md#verify-tray-interactions)。 |
| `dracula ui-review journey` | [執行原生與 WebUI 情境測試](docs/ui-review.md#run-a-journey)，預載測試資料、重啟後檢查狀態，並逐步截圖。 |
| `dracula ui-review journey --config icons` | [檢查 45 個不依賴字型的圖示](docs/ui-review.md#check-for-blank-or-repeated-icons)，找出深淺色主題下的空白或重複圖案。 |

回到 Dracula 根目錄執行 `dracula sync ../MyNotes`，即可更新框架套件。同步前會檢查本機修改，保留應用程式、建置腳本與 Blood 鎖檔。

<details>
<summary>驗證框架與產生預覽圖</summary>

```sh
dracula check
dracula lint
dracula test
dracula preview
blood run tools/ci.blood -- --release
```

請在 Dracula 根目錄執行。`preview` 以離屏視窗產生 `dist/starter.png`。最後一行會在本機測試封裝、安裝臨時 CLI 並驗證更新，不會發佈版本。

</details>

---

[開發指南](docs/guide.zh-Hant.md) · [既有專案接入指南](docs/adoption.md) · [核心套件](pkg/dracula) · [系統匣與選單列外掛](pkg/dracula_tray)

Dracula 的桌面 API 與 CLI 設計參考了 [MyGo](https://github.com/egoist/mygo) 和 [Native Shell](https://github.com/longbridge/nsh)。
詳見[功能對照與測試範圍](docs/framework-comparison.md)。

## 授權

Dracula 採用 [MIT 授權條款](LICENSE)。CLI 會在每個 Dracula 套件中附上授權檔，並保留應用程式自己的授權檔。
