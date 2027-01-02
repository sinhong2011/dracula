# Daybook 的原生介面

> 在 Blood 行程表中混用 WinUI 3 控制項或 macOS Liquid Glass，實測選單蓋住原生按鈕時如何處理點擊與焦點。

在月曆選一天，將專注時間設為 **45 分鐘**，再勾選一項工作。關閉側邊欄的原生介面選項，日期、時長與勾選狀態都會保留。[Daybook](https://github.com/sinhong2011/dracula/tree/main/examples/daybook) 的原生控制項和 Blood 元件共用同一份資料。

**請使用 `main` 分支。** [v0.6.0 安裝包](https://sinhong2011.github.io/dracula/guide/zh-hant/installation)尚未收錄 Daybook 和這些原生整合功能。可以先在瀏覽器試用 [Blood 月曆](https://sinhong2011.github.io/dracula/guide/zh-hant/components/calendar)，再開啟桌面版操作系統原生控制項。

## 從原始碼啟動

安裝 Git 和 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30)，將兩者加入 PATH。macOS 可用 `xcode-select --install` 安裝 Xcode Command Line Tools。Windows 需安裝 Visual Studio C++ x64 建置工具、Windows SDK，以及含 Clang 和 `lld-link` 的 LLVM。

```sh
git clone --branch main https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

若已有原始碼，在儲存庫根目錄執行最後一行即可。Windows 預設使用 Blood 元件，支援原生介面的 Mac 則預設啟用兩個選項。Daybook 使用本機範例資料，結束程式後會重設。

## Windows 11 x64 與 WinUI 3

側邊欄導覽、月曆、時長與主題按鈕、約會列交由 WinUI 處理。Blood 負責週曆、工作清單和篩選選單。

[![Windows 上的 Daybook。全部項目選單展開在 WinUI 側邊欄上方，月曆選中 10 月 14 日。](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png)](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png)

實機截圖 · Windows 11 · [淺色](https://sinhong2011.github.io/dracula/images/daybook-winui.png) · [深色](https://sinhong2011.github.io/dracula/images/daybook-winui-dark.png)

### 建置轉接器

1. 安裝 **Windows App Runtime 1.8 x64** 和含 C++/WinRT 的 Windows SDK。解壓縮 `Microsoft.Web.WebView2` 版本 `1.0.3650.58` 的 NuGet 套件，取得中繼資料檔。
2. 在 **x64 Native Tools Command Prompt** 切換到儲存庫根目錄。依照[路徑設定說明](https://github.com/sinhong2011/dracula/blob/main/sdk/winui/BUILD.md#generate-headers-and-build)，將 `RUNTIME` 設為 x64 執行階段目錄，`WEBVIEW` 設為套件內 `lib\Microsoft.Web.WebView2.Core.winmd` 的完整路徑。
3. 將轉接器和 Daybook 建置到同一個目錄。

```text
set "OUT=%TEMP%\dracula-winui-x64"
blood run tools/build_winui.blood -- --out "%OUT%" ^
  --runtime "%RUNTIME%" --webview "%WEBVIEW%"
blood build daybook.main --release --frozen -o "%OUT%\Daybook.exe"
"%OUT%\Daybook.exe"
```

若側邊欄缺少 **WinUI 3** 選項，請檢查執行檔旁是否有 `dracula_winui.dll` 和 `Dracula.Typography.xaml`。應用程式和轉接器應以同一版原始碼建置，兩端都使用 **ABI 2**。檔案缺漏、版本不相容或系統不支援時，仍可使用 Blood 元件。

按 **F6** 進入第一個原生控制項，**Shift+F6** 進入最後一個，**Tab** 移動焦點。在原生控制項內按 **F6** 可回到 Blood。

### 從點擊追到狀態更新

[專注時間選項](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/pages.blood)會為每個原生按鈕預留位置。以 45 分鐘為例，畫面配置使用編號 23。

```blood
dracula.winui_slot(mut v, "minutes-45", 23, .Fill, .Fixed(36.0))
```

[Windows 端程式碼](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/windows.blood)以相同編號，依據目前的模型 `s` 建立按鈕資料。

```blood
let item = dracula.WinUIItem {
    slot: 23, kind: .Button
    text: dracula.tr(s.lang, "45 min", "45 分鐘", "45 分钟")
    state: if s.minutes == 45 { 1 } else { 0 }
}
```

畫面配置完成後，將項目傳給 `windows.sync`。點擊按鈕時，`windows.pop()` 會收到 `slot = 23`、`value = 1` 的事件。Daybook 將它轉為 `Msg.Duration(45)`，交給 Blood 按鈕共用的更新函式。詳見[四種控制項的事件對照表](https://github.com/sinhong2011/dracula/blob/main/docs/native-winui.md#control-and-event-reference)。

## macOS 與 Liquid Glass

在 Mac 上執行 `blood run daybook.main` 即可使用內建的 AppKit 轉接器。側邊欄的兩個選項可以分別切換。

- **玻璃材質**在側邊欄、月曆、按鈕和行程卡片下方加入原生材質。文字與輸入仍由 Blood 處理。
- **原生工具列**將搜尋、語言和外觀切換交給 AppKit 按鈕。關閉兩個選項即可使用全 Blood 介面。

[![M1 Pro 上的深色 Daybook。行程摘要覆蓋部分玻璃側邊欄，右上角是原生工具列。](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png)](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png)

實機截圖 · Mac M1 Pro · [淺色](https://sinhong2011.github.io/dracula/images/daybook-mac.png) · [深色](https://sinhong2011.github.io/dracula/images/daybook-mac-dark.png)

macOS 26 起使用 Liquid Glass，舊版使用 Vibrancy。開啟系統的**減少透明度**後會改用不透明底色。需要顯示原生材質的區域，畫布和上層容器都要保持透明。

每幀先同步玻璃材質，再同步工具列，最後讀取按鈕事件。以下摘自 [Daybook 的視窗迴圈](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood)，假設兩個選項都已開啟。

```blood
let host = runner.window_handle(ui.app.MAIN)
let p = a.theme().palette(a.state.lang)
let bar = native_bar(a)
a.state.layers = panels.sync(mut runner, ui.app.MAIN, p) != .Unavailable
a.state.glass = bar.sync_window(mut runner, ui.app.MAIN) != .Unavailable
if a.state.glass && bar.pop(host) is .Some(id) && !covered(a.state) {
    let msg = match id {
        1 => Msg.Page(.Search)
        2 => Msg.Language
        _ => Msg.Cycle
    }
    let _ = runner.send(mut a, ui.app.MAIN, move msg, update)
}
```

視窗寬度不足時，請保留 Blood 工具列作為替代。若直接管理場景，可用 [GlassBar.sync_scene](https://github.com/sinhong2011/dracula/blob/main/docs/native-glass.md#blood-overlays-and-the-appkit-toolbar)。

## 驗證浮層行為

保持原生控制項開啟，在「行程」頁操作三種 [Blood 浮層](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/overlays.blood)。

| 開啟 | 操作與結果 | 實機截圖 |
| --- | --- | --- |
| **全部項目** | 點擊選單外的月曆日期。選單會關閉，原先選取的日期維持不變。 | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-menu.png) |
| **行程摘要**（時鐘） | 點擊語言按鈕。摘要會關閉，語言不變。 | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-popover.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png) |
| **重設行程**（循環箭頭） | 點擊對話框外側，對話框仍然開啟。按 **Escape** 取消，焦點回到原按鈕。 | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-dialog.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-dialog.png) |

浮層開啟時仍需每幀同步。背景遮罩的範圍由所在的 stack 決定。若要涵蓋整個視窗，讓 stack 貼齊視窗邊緣，內距設在內容區。局部浮層只攔截互動範圍內的點擊，完全被遮住的原生控制項會讓出焦點。純提示文字不會攔截點擊。
