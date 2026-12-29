<h1 align="center">Dracula</h1>

<p align="center">用 <a href="https://github.com/anomalyco/blood">Blood</a> 開發 Windows 與 macOS 原生桌面應用程式。</p>
<p align="center"><a href="README.md">English</a> · <strong>繁體中文</strong> · <a href="README.zh-Hans.md">简体中文</a></p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/starter-zh-Hant-dark.png">
    <img src="docs/images/starter-zh-Hant-light.png" width="780" alt="Dracula 待辦清單範例，包含語言切換與深淺色主題">
  </picture>
</p>

Dracula 負責管理視窗、文字輸入、轉場與剪貼簿回饋。你可以把應用程式的狀態放進 `Model`，用 Blood 的 `ui.View` 畫出介面，再由 `update` 處理操作。從[待辦清單](examples/starter/main.blood)就能看到這三者如何配合。

[用 Blood 套件管理器安裝](docs/package.md)

## 執行範例

安裝 [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) 和 PowerShell 7。將 `blood` 加入 `PATH`，或將 `BLOOD_EXE` 設為執行檔的完整路徑。

| 平台 | 原生建置工具 |
| --- | --- |
| Windows x64 | Visual Studio C++ x64 Build Tools、Windows SDK、LLVM Clang 與 `lld-link` |
| macOS | Xcode Command Line Tools |

在 PowerShell 7 執行下列指令。

```powershell
git clone https://github.com/sinhong2011/dracula.git
Set-Location dracula
./dracula.ps1 doctor
./dracula.ps1 fetch
./dracula.ps1 run
```

試著輸入一筆待辦事項，先別按 Enter，直接在側欄切換到 **EN** 或 **简体**。介面與內建範例會跟著切換語言，輸入中的草稿會保留原文。關閉範例後，這次新增的資料就會清除。

## 建立自己的應用程式

在 Dracula 根目錄執行，請選擇尚未存在的目標目錄。

```powershell
./dracula.ps1 new ../MyNotes
Set-Location ../MyNotes
./dracula.ps1 fetch
./dracula.ps1 test
./dracula.ps1 run
```

從 `app/main.blood` 開始修改。新專案包含框架原始碼、建置腳本與鎖檔，可以獨立建置。請將 `dracula.lock` 和 `package.lock` 一併納入版本控制。

**已有 Blood 專案？** 依照[接入指南](docs/adoption.md)加入 Dracula，保留現有的建置腳本與原生程式碼。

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

## 依功能找範例

| 需求 | 參考實作 |
| --- | --- |
| 文字輸入、鍵盤操作與主題切換 | [待辦清單](examples/starter/main.blood) · [互動測試](examples/starter/main_tests.blood) |
| 主視窗搭配浮動面板 | [多視窗範例](pkg/dracula/windows_tests.blood) |
| 自訂原生事件迴圈與處理順序 | [Pump](pkg/dracula/pump.blood) · [事件測試](pkg/dracula/pump_tests.blood) |
| 轉場、滑桿與圖表 | [動效](pkg/dracula/motion.blood) · [控制項](pkg/dracula/adjust.blood) · [圖表](pkg/dracula/charts.blood) |
| 繁中、簡中與英文介面 | [語系與格式化](pkg/dracula/i18n.blood) · [翻譯測試](pkg/dracula/i18n_tests.blood) |
| Windows 多語系統匣選單 | [系統匣範例](examples/traydemo/main.blood) · 在框架根目錄執行 `./dracula.ps1 run -Tray` |

## 建置與分析

以下指令都可以在框架根目錄或新專案中執行。

| 指令 | 用途 |
| --- | --- |
| `./dracula.ps1 build --release` | 將最佳化的執行檔輸出至 `dist/`。 |
| `./dracula.ps1 build --watch --profile` | 存檔後自動建置，顯示編譯耗時與快取命中次數。要使用新版執行檔，請自行重啟程式。 |
| `./dracula.ps1 cache stats` | 分別顯示工作區與共用快取的空間用量。 |
| `./dracula.ps1 cache clean --dry-run` | 預估目前工作區可釋放的空間。 |

回到 Dracula 根目錄執行 `./dracula.ps1 sync ../MyNotes`，即可更新框架套件。同步前會檢查本機修改，保留應用程式、建置腳本與 Blood 鎖檔。

<details>
<summary>驗證框架與產生預覽圖</summary>

```powershell
./dracula.ps1 check
./dracula.ps1 lint
./dracula.ps1 test
./dracula.ps1 preview
./tools/scaffold_tests.ps1 -Build
```

請在 Dracula 根目錄執行。`preview` 以離屏視窗產生 `dist/starter.png`。範本測試會建置一般視窗與系統匣兩個專案，並確認同步時能保護本機修改。

</details>

---

[開發指南](docs/guide.zh-Hant.md) · [既有專案接入指南](docs/adoption.md) · [核心套件](pkg/dracula) · [Windows 系統匣外掛](pkg/dracula_tray)

Dracula 的桌面 API 與 CLI 設計參考了 [MyGo](https://github.com/egoist/mygo) 和 [Native Shell](https://github.com/longbridge/nsh)。

## 授權

Dracula 採用 [MIT 授權條款](LICENSE)。CLI 會在每個 Dracula 套件中附上授權檔，並保留應用程式自己的授權檔。
