# Dracula 開發指南

[回到首頁](../README.zh-Hant.md) · [既有專案接入指南](adoption.md) · [建置分析與快取](#建置分析與快取) · [開發與驗證](#開發與驗證)

用 Blood 寫原生桌面工具。新專案直接從 `app/main.blood` 的狀態、畫面與事件開始。視窗生命週期、主題、通知、剪貼簿回饋、輸入與測試工具由 `dracula` 提供。Windows 系統匣與 macOS 選單列共用獨立的 `dracula.tray` 套件。

Dracula 參考 [MyGo 的桌面 API 與 CLI](https://github.com/egoist/mygo) 和 [Native Shell 的共用元件與狀態](https://github.com/longbridge/nsh)，以 Blood 的 `ui.View`、`ui.Scene` 與 `ui.app.Runner` 實作。CLI 與封裝工具都以 Blood 編寫，不需要 PowerShell 或 Go。一般原生 app 也不需要 Node 或 WebView。

## 建立第一個 app

依照 [Blood 0.0.30 快速入門](blood-0.0.30.md)準備目前原始碼版本的 `dracula`。以下指令會建立 `MyNotes` 並下載鎖定的相依套件，目標目錄必須尚未存在。

```sh
dracula doctor
dracula new MyNotes
cd MyNotes
dracula test app
dracula run
```

- 預設的[待辦清單](../examples/starter/main.blood)支援中文輸入、Enter 新增、完成與移回、複製及明暗切換。關閉視窗後資料會清除。
- 想從簡單的[計數器](../examples/minimal/main.blood)開始可用 `dracula new Counter --template minimal --run`。要做[常駐工具](../examples/traydemo/main.blood)，在 Windows 或 macOS 用 `dracula new MyTimer --template tray`。macOS 的 AppKit 事件迴圈需在主執行緒運行。
- `dracula build --release` 在 Windows 產生 `dist/MyNotes.exe`。視窗標題在 `app/main.blood` 的 `TITLE`，版本與 Windows 產品資訊在 `app/package.blood`。
- `dracula package` 會在 `dist/` 產生 Windows ZIP、含臨時簽章的 macOS 應用程式 ZIP 或 [Linux tar.gz](linux.md#package-and-install)，另附 SHA-256 校驗檔。加上 `--installer` 可建立安裝程式，Windows 需要 NSIS 3。
- Windows 與 macOS 可用 `--sign` 加上[發行簽章](signing.md)，用 `--updates` 產生[簽署更新](updates.md)。更新程式使用系統的 `curl` 下載檔案。[擴充工具](extensions.md)的簽署與驗證指令需要 OpenSSL。

Windows 需安裝 LLVM、Visual Studio C++ x64 Build Tools 和 Windows SDK。CLI 先讀取 `BLOOD_EXE`，再查找 `%LOCALAPPDATA%\Programs\Blood-0.0.30\bin\blood.exe` 與 PATH。macOS 需安裝 Xcode Command Line Tools。若套件尚未下載，在專案目錄執行 `dracula fetch`。

## 混用原生與 Blood 元件

在原始碼根目錄執行 `blood run daybook.main`，開啟 Daybook 的「行程」頁。試試「全部項目」選單和「行程摘要」，點擊外側只會關閉浮層。「重設行程」則會擋住外側點擊，按 Escape 可取消。

**macOS** 可分別啟用 [AppKit 玻璃材質與原生工具列](native-glass.md)。每幀先同步 `GlassLayers`，再呼叫 `bar.sync_window(mut runner, ui.app.MAIN)`，最後用 `bar.pop(host)` 讀取操作。工具列位於 Blood 主畫面與[浮層](native-glass.md#blood-overlays-and-the-appkit-toolbar)之間。完全被遮住的按鈕會讓出焦點，也無法透過 AppKit 直接觸發。局部浮層只攔截互動範圍內的點擊。要連視窗邊緣一起擋住，將內距放在內容區，讓最外層的 stack 貼齊視窗。

**Windows 11 x64** 安裝 Windows App Runtime 1.8 後，依照[建置說明](../sdk/winui/BUILD.md)加入 [WinUI 3 導覽列、月曆、按鈕與行程列](native-winui.md)，用 F6 切換焦點。請用同一版原始碼重建 Blood 應用程式和 ABI 2 的 DLL。缺少轉接器或版本不符時，Daybook 會沿用 Blood 元件。浮層開啟時維持每幀呼叫 `WinUI.sync`，框架會依照[浮層的互動範圍](native-winui.md#overlay-input-and-focus)自動分派點擊。部分遮住的原生元件仍可在可見區操作，完全遮住的元件會讓出焦點。純提示文字不會攔截點擊。

## 一個畫面的寫法

在產生的專案中，每個 app 自訂 `Model` 與 `Msg`。以下是完整的單頁入口。替換範本時，記得同步改寫原本驗證待辦清單的 `app/main_tests.blood`。

```blood
namespace app

@derive(Copy) enum Msg { Add }
@derive(Copy) struct Model { count: u64 = 0 }

fn draw(app: dracula.App<Model>, mut v: ui.View<Msg>) {
    let p = dracula.palette(app.dark, .ZhHant)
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
    provide { dracula.SystemFontHost, ui.WindowHost } {
        dracula.run(dracula.Window { fonts: dracula.system_fonts(), title: "Counter", width: 640.0, height: 420.0 },
            dracula.App.new(Model {}), draw, update)
    }
}
```

## 語言與翻譯

把 `dracula.Locale` 放在視窗的 Model。一般範本預設繁體中文，側欄可即時切換繁中、簡中和英文。切換時只翻譯介面和內建範例，保留輸入中的草稿、自訂待辦和完成狀態。系統匣範本在啟動時讀取 [main.blood](../examples/traydemo/main.blood) 裡的 `LANGUAGE` 常數，視窗和原生選單使用同一種語言。應用程式可自行讀取系統語系或保存使用者偏好。

```blood
let lang = dracula.locale("zh-HK")
let title = dracula.tr(lang, "Settings", "設定", "设置")
let page = dracula.tr(lang, "{0} of {1}", "共 {1} 項，第 {0} 項", "共 {1} 项，第 {0} 项")
let label = dracula.format_text(page, ["2", "9"])  // 共 9 項，第 2 項
```

- `locale` 接受 `zh_TW.UTF-8` 等寫法。`Hant` 和 `Hans` 優先於地區。港、澳、台及 `yue` 預設繁中，單獨的 `zh` 預設簡中，其餘未支援的語言用英文。用 `locale_tag` 取得 `en`、`zh-Hant` 或 `zh-Hans`。
- `tr` 的譯文依序為英文、繁中、簡中。缺少譯文時只讓該字串回退到英文。`format_text` 可調換或重複欄位，保留未知欄位，`{{` 和 `}}` 可顯示大括號。插入值只當成文字處理。

## 選擇視窗入口

| 需求 | 入口 | 可執行的參考 |
| --- | --- | --- |
| 一個主視窗 | `dracula.run` 持有 runner。正常離開回傳 0，視窗開啟失敗回傳 2 | [starter](../examples/starter/main.blood) |
| 自訂關閉、計時器、原生宿主 | `dracula.next` 每次推進一輪。在 `subscribe` 宣告 `sh.on_close`、`sh.every`、`sh.at`，外層持有並關閉 runner | [traydemo](../examples/traydemo/main.blood) |
| 主視窗與臨時浮動面板 | `dracula.next_multi` 接受自訂視窗 ID。依狀態宣告附屬視窗，停止宣告即釋放，所有視窗共用同一份 model | [主視窗與面板測試](../pkg/dracula/windows_tests.blood) |
| 自訂事件順序、焦點復原、隱藏視窗 | `dracula.Pump` 接受現有的 `ui.Window` 與 `ui.Scene` | [單筆與批次測試](../pkg/dracula/pump_tests.blood) |

`run`、`next`、`next_multi` 使用同一套 `App<S>`。應用程式持有 `state`，以 `dark` 和 `visible` 控制主視窗。使用 `next` 系列時，要自行 `defer runner.close()`。有附屬視窗時，可在主視窗掛上 `on_close`，明確指定何時 `cmds.quit()`。隱藏唯一視窗前，先確保有可靠的還原途徑。

### 元件與回饋

- [原生動效](../pkg/dracula/motion.blood)可套在既有樣式上，例如 `v.style(dracula.transition(base, .Pane))`。新頁面在固定父層下換 key，控制項則保持相同 key。需要在進場第一格取得焦點時使用 `dracula.transition(base, .Pane, true)`，保留位移並跳過淡入。`scene.prefer(.Instant)` 立即呈現最終狀態。
- [控制項](../pkg/dracula/controls.blood)包含 `toggle`、`progress_ring` 和 `floating_panel`。使用 `.Dismiss(msg)` 處理選單外點擊，使用 `.Dialog` 建立遮罩。應用程式仍需停用被遮住的鍵盤作用域。
- [數值控制項](../pkg/dracula/adjust.blood)提供 `percent_slider`、`segmented` 和 `hover_style`。滑桿可用方向鍵、Page Up、Page Down、Home、End 操作，只有指定的控制項才會攔截滾輪。拖曳中直接跟隨指標，程式調整數值時平滑移動。
- [佈局](../pkg/dracula/layout.blood)的 `split` 建立 `sidebar`、`content` 兩個固定作用域。自訂畫面可直接混用 `ui.View` 和 `ui.kit`。
- [元件](../pkg/dracula/kit.blood)包含 `label`、`paragraph`、`fit`、`action`、`nav_item`、`field` 和 `notice`。可用 `dracula.Palette { accent: brand, ..dracula.palette(app.dark) }` 更換主色。需要省略文字時，`fit` 按實際字寬保留完整字素。
- `field` 的 key 直接對應輸入框。用 `ui.TextField.apply_change` 套用編輯。預編字串存在時，框架暫停 Enter 提交。其他送出途徑也應檢查 `marked_line`。
- `app.flash("已儲存")` 預設持續 2400 ms。後來的通知取代舊期限。傳入 `app.flash("失敗", true, 0)` 可保留錯誤，`app.flash("")` 清除。畫面自行選擇如何顯示 `app.message` 與 `app.error`。
- `app.copy_text(text, "已複製", "無法寫入剪貼簿")` 在本輪結束時透過主視窗寫入，依實際結果提示。同輪只執行最後一次要求。空字串會清空剪貼簿。
- 既有卡片或自訂列可在建立後呼叫 `dracula.activate(mut v, title, move msg)`，用第四個參數 `.Radio(selected)` 或 `.Switch(enabled)` 同步輔助使用狀態。每個動作只綁一次。
- [圖表](../pkg/dracula/charts.blood)提供 `progress`、`sparkline` 和 `mirrored_bars`，使用 app 的尺寸、色彩與控制項 ID。折線與雙向柱狀圖以唯讀切片接收固定數量的取樣。樣本不齊時只畫基線或格線。
- [Page.at](../pkg/dracula/page.blood) 以總筆數、每頁筆數和目前列索引算出 `start..end`。資料縮減時會退回最後一個有效頁。按鈕使用 `previous` 和 `next`，用 `page.keys` 將 Page Up、Page Down 綁到相同的列索引。
- `dracula.testing.click` 和 `right_click` 依已掛載的 `ui.Id` 定位。右鍵點在列的左側，避開右端的按鈕。用 [starter 測試](../examples/starter/main_tests.blood) 的 `route` 接回原本的 `update`，再核對模型和畫面變化。

## 在多個專案維護同一份框架

`dracula new` 會將框架原始碼、測試與鎖檔放進 workspace。請提交 `dracula.lock` 和 `package.lock`，並將業務程式碼放在 `app/`。所有範本直接使用全域 CLI。

已有 Blood app 可先按[接入指南](adoption.md)準備 workspace，保留原有建置腳本。`adopt`、`sync` 和 `update` 都由 Blood CLI 執行。在專案的上層目錄執行適用的指令。

```sh
dracula adopt MyApp/desktop
dracula sync MyNotes
dracula test app --project MyNotes
```

`sync` 先比對 `dracula.lock` 與所有受管來源，再更新框架檔案。若本機修改或移除受管檔，或新版移除了舊版的來源，會在寫入前停止，需先人工合併。它保留 `app/`、建置腳本、workspace 與 Blood 鎖檔。若框架升級牽涉工具鏈或外部依賴，需另行更新上述檔案。也可選用 [Git 套件](package.md)。已安裝全域 CLI 的專案可在工作區執行 `dracula update`，從本機工具包同步框架。

## 建置分析與快取

在原生專案根目錄執行下列指令。也可用 `--project DIR` 選擇含 `workspace.blood` 的目錄。

```sh
dracula build --profile
dracula build --profile --json
dracula build --profile --linker clang
dracula cache stats
dracula cache stats --json
```

`build --profile` 預設測量開發建置，加入 `--release` 可測量最佳化建置。成功後會印出階段耗時與快取命中數，將原始分析寫入 `dist/<名稱>.profile.json`。加入 `--json` 可直接讀取標準輸出的 JSON。

- `wall_ns` 是編譯器總時間，未計工具鏈初始化和封裝。各階段可能平行執行，不能直接相加。
- `emit.compiled` 是實際編譯的原生物件數。`emit.artifact_hit` 為真時直接重用完整產物。

### 存檔後自動建置

`dracula dev` 會建置並啟動 app，存檔後重新建置。建置失敗時會保留上一個可用的視窗，成功後才重啟。`dracula build --watch` 只更新執行檔。按 Ctrl+C 結束監看。已下載相依套件時可用 `dracula dev --offline` 跳過啟動時的下載。

原生監看器約每 100 毫秒掃描一次，等檔案穩定約 120 毫秒後建置。監看 Blood、鎖檔、C、Objective-C 和常用資源，略過 `.git`、`.blood`、`.build`、`dist`、`target`、`lib` 及 `node_modules`。每輪都會啟動 Blood 重用磁碟快取。外部原生庫仍需用專案自己的流程更新。

原生監看器支援[受管 WebUI 即時更新](bridge.md#refresh-a-running-page)，也可同時使用 `--profile`、`--json`、`--linker`。`dracula build --watch --profile --json` 每次成功在標準輸出寫一行 JSON，診斷訊息送到標準錯誤。

### 連結方式與快取

`--linker auto` 是預設值，沿用 Blood 和目前環境的設定。`--linker clang` 只在這次建置或監看期間讓 Clang 驅動連結，Windows 設定 `BLOOD_WIN_DIRECT_LLD=0`，macOS 設定 `BLOOD_DIRECT_LD=0`。兩者可使用相同的底層連結器。比較時請分別改動一行程式，避免直接命中完整產物。

`link` 包含原生相依項檢查和 C 編譯。若只改一行程式且 `emit.compiled` 已降到 1，連結仍然很慢，可比較 C 物件的寫入時間，檢查共用標頭、平台 SDK 和編譯旗標。若腳本另建 workspace，請將 `--project` 指向實際編譯的目錄。

`dracula cache stats` 只讀取快取。Blood 0.0.30 的 `current` 只計入目前 workspace 的預設 `f52` 資料庫。`workspaces` 已包含它，也包含舊版本留下的 `f43`，請勿重複加總。`standard_library` 計算 `k2-std`，另有共用物件、已下載套件及工具鏈。可用 `BLOOD_CACHE_DIR` 指定專案外的絕對路徑，或用 `BLOOD_OBJ_CACHE`、`BLOOD_PKG_CACHE` 分別調整物件和套件快取。

清理前建議先用 `--dry-run` 確認影響範圍。

- `dracula cache clean --dry-run` 只估算目前專案的預設 `f52`，保留具名 slot、舊格式、共用物件、套件、其他專案和 `dist/`。設定 `BLOOD_DB` 時禁止清理，實際清理也會檢查使用鎖。
- **`dracula cache clean --all --dry-run` 預覽所有共用此快取的 Blood 專案，包括未使用 Dracula 的專案。** 移除 `--dry-run` 後會呼叫 Blood 的 `cache prune --max-gb 0`，保留已下載套件。兩種清理均支援 `--json`。

## 開發與驗證

在原生專案執行 `dracula check`、`dracula lint` 和 `dracula test`。測試預設使用原生引擎，`dracula test app` 只測 app 套件。要快速驗證純邏輯，可在[更新範本](update-client.md)執行 `dracula test app --vm -k "update suppression"`。視窗、系統整合與外部函式仍需原生測試。

在框架根目錄執行 `dracula preview` 可產生 `dist/starter.png`。執行 `blood run tools/ci.blood` 會檢查並測試 CLI、框架、WebUI 和封裝流程。加上 `-- --release` 會建立工具包與範例封裝，並在獨立目錄驗證解壓、安裝和離線建立專案。

[既有專案接入指南](adoption.md) 整理了單筆與批次事件、選取還原、原生資料交換、文字換行、數值控制及轉場實例。
