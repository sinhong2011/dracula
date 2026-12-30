# Dracula 開發指南

[回到首頁](../README.zh-Hant.md) · [既有專案接入指南](adoption.md) · [建置分析與快取](#建置分析與快取) · [開發與驗證](#開發與驗證)

用 Blood 寫原生桌面工具。新專案直接從 `app/main.blood` 的狀態、畫面與事件開始。視窗生命週期、主題、通知、剪貼簿回饋、輸入與測試工具由 `dracula` 提供。Windows 系統匣與 macOS 選單列共用獨立的 `dracula.tray` 套件。

以 [MyGo 的桌面 API 與 CLI](https://github.com/egoist/mygo) 和 [Native Shell 的共用元件與狀態](https://github.com/longbridge/nsh) 為設計參考。實作直接使用 Blood 的 `ui.View`、`ui.Scene` 與 `ui.app.Runner`。專案不依賴 Go、Rust、Node 或 WebView。

## 建立第一個 app

若已依[安裝說明](../README.zh-Hant.md)裝好 CLI，可從任意目錄執行 `dracula new MyNotes --template minimal --run`。進入 MyNotes 後，用 `dracula dev` 監看檔案、重新建置及重啟。使用 `dracula package` 為目前平台產生 ZIP 和校驗碼。

在 Dracula 根目錄以 PowerShell 7 執行。目標目錄必須尚未存在。

```powershell
./dracula.ps1 doctor
./dracula.ps1 fetch
./dracula.ps1 new ../MyNotes
Set-Location ../MyNotes
./dracula.ps1 test
./dracula.ps1 run
```

- 一般範本是[待辦清單](../examples/starter/main.blood)，支援中文輸入、Enter 新增、完成與移回、複製、明暗切換。僅保留本次執行的資料。
- 從 Dracula 根目錄執行 `./dracula.ps1 new ../MyTimer -Tray` 可建立[常駐工具](../examples/traydemo/main.blood)。按關閉會收至系統匣，點圖示可還原。若無法註冊圖示，關閉視窗會退出。
- 在產生的專案執行 `./dracula.ps1 build -Release`，Windows 輸出為 `dist/MyNotes.exe`。視窗名稱在 `app/main.blood` 的 `TITLE`，版本和 Windows 產品資訊在 `app/package.blood`。

[Blood **0.0.26**](https://github.com/anomalyco/blood/releases/tag/v0.0.26) 的桌面套件已在 Windows x64 和 Apple M1 Pro（macOS 27.3）執行原生測試。macOS 選單列支援需使用 main 分支，並在主執行緒執行 AppKit 事件迴圈。Windows 建置使用 LLVM Clang、lld-link、Visual Studio C++ x64 Build Tools 和 Windows SDK。指令先讀 `BLOOD_EXE`，再查找 `%LOCALAPPDATA%\Programs\Blood-0.0.26\bin\blood.exe` 與 PATH。初次使用若缺少鎖定的 Blood 套件，先執行 `./dracula.ps1 fetch`。

在 macOS 上也可以直接使用 Blood 與 Xcode Command Line Tools。從框架根目錄執行下列指令。

```sh
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
blood build --release --frozen starter.main -o starter
```

## 一個畫面的寫法

在產生的專案中，每個 app 自訂 `Model` 與 `Msg`。以下是完整的單頁入口。替換範本時，記得同步改寫原本驗證待辦清單的 `app/main_tests.blood`。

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

已有 Blood app 時，可以沿用原本的目錄和建置腳本。依照[接入指南](adoption.md)準備 workspace，再從框架根目錄執行 `./dracula.ps1 adopt ../MyApp/desktop`。

`new` 把當前版本的套件原始碼、測試、Blood 鎖檔和建置工具帶入新 workspace。可單獨搬移或提交專案。將業務程式碼放在 `app/`，共用修正放回 Dracula 的 `pkg/`。請把 `dracula.lock` 和 `package.lock` 一起納入版本控制。

```powershell
# 在 Dracula 根目錄更新既有專案
./dracula.ps1 sync ../MyNotes
../MyNotes/dracula.ps1 test
```

`sync` 先比對 `dracula.lock` 與所有受管來源，再更新框架檔案。若本機修改或移除受管檔，或新版移除了舊版的來源，會在寫入前停止，需先人工合併。它保留 `app/`、建置腳本、workspace 與 Blood 鎖檔。若框架升級牽涉工具鏈或外部依賴，需另行更新上述檔案。也可選用 [Git 套件](package.md)。已安裝全域 CLI 的專案可在工作區執行 `dracula update`，從本機工具包同步框架。

## 建置分析與快取

Windows 和 macOS 均可用 PowerShell 7 執行。未指定 `--project` 時，指令作用於腳本所在的 workspace。新專案會帶上這些指令。既有 app 可從 Dracula 根目錄指定目標，無需覆蓋 app 自己的建置腳本。

```powershell
./dracula.ps1 build --profile
./dracula.ps1 build --watch --profile --project ../MyNotes
./dracula.ps1 build --watch --profile --linker clang
./dracula.ps1 build --project ../MyNotes --profile --json
./dracula.ps1 cache stats
./dracula.ps1 cache stats --project ../MyNotes --json
./dracula.ps1 cache clean --dry-run
./dracula.ps1 cache clean --all --dry-run
```

`build --profile` 預設用開發模式，加 `--release` 可量最佳化建置。成功後會顯示各階段耗時與命中數，並將 Blood 的原始分析存到目標的 `dist/<名稱>.profile.json`。加 `--json` 可將標準輸出直接交給 `ConvertFrom-Json`。看 `wall_ns` 了解編譯器總時間，`emit.compiled` 是實際編譯的原生物件數，`emit.artifact_hit` 表示直接重用了完整產物。階段時間可能包含平行工作，請勿相加。測量範圍不含腳本啟動、外部原生庫的準備或封裝。

### 存檔後自動建置

`build --watch` 先建置一次，再監看目標 workspace。存檔失敗或編譯出錯後仍會等待下一次修改，按 Ctrl+C 結束。配合 `--profile --json`，每次成功在標準輸出寫一行 JSON，診斷訊息送到標準錯誤。這個模式只更新執行檔，不會重啟 app。

監看範圍包括 Blood、鎖檔、C/C++ 和 Objective-C 來源、靜態庫與常用資源，略過 `.git`、`.blood`、`.build`、`dist`、`target` 及 `node_modules`。每約 40 毫秒檢查一次變更事件，連續修改會等約 60 毫秒後合併建置。若 Rust 程式碼有變，仍須用 app 原本的流程更新靜態庫。

Blood 0.0.26 已移除 `blood daemon`。`--watch` 保留 PowerShell 和工具鏈環境，每輪啟動 Blood 驗證磁碟快取。若想衡量開發時的等待時間，請分別記錄存檔到建置完成的時間、`wall_ns` 與 `link`，這三者的測量範圍不同。

### 連結方式與快取

`--linker auto` 是預設值，沿用 Blood 和目前環境的設定。`--linker clang` 只在這次建置或監看期間讓 Clang 驅動連結，Windows 設定 `BLOOD_WIN_DIRECT_LLD=0`，macOS 設定 `BLOOD_DIRECT_LD=0`。兩者可使用相同的底層連結器。比較時請分別改動一行程式，避免直接命中完整產物。

`link` 包含 Blood 管理的原生相依項檢查和 C 編譯。若改一行程式後 `emit.compiled` 已經降到 1，`link` 仍然很慢，可比對兩次建置間 C 物件的寫入時間，檢查共用標頭、平台 SDK 和編譯旗標。專案外的 PowerShell 啟動時間要另計。在 macOS 上，或 Windows 的 PowerShell 7 已載入 Visual Studio x64 開發環境時，`build` 直接呼叫建置腳本。一般 Windows 終端仍在子程序初始化開發環境，保留呼叫端的設定。

指定的專案須有 `workspace.blood`，建置時須使用產生的 `app/` 結構或在根目錄的 `package.blood` 宣告 `entry: "名稱.main"`。有原生橋接的專案需先備妥對應平台的程式庫。若建置腳本會另建 workspace，請把 `--project` 指向實際編譯的目錄。

- `cache stats` 分列目前專案、全部 workspace、共用物件、下載的套件與工具鏈。全部 workspace 已包含目前專案。可設定 `BLOOD_CACHE_DIR` 指向專案外的絕對路徑。
- `cache clean` 只清理由 Blood 0.0.26 記錄為目標 workspace 的預設編譯資料庫，保留共用物件、套件、其他專案及 `dist/`。具名 slot 和自訂資料庫不在單一專案清理範圍內。設定了 `BLOOD_DB` 或無法取得使用鎖時會停止。先加 `--dry-run` 可查看預估大小，兩種清理均支援 `--json`。
- **`cache clean --all` 會影響同一快取下所有 Blood 專案，包括未用 Dracula 的專案。** 它呼叫 Blood 的 `cache prune --max-gb 0`，保留已下載套件。建議先預覽，日常開發可保留快取以加快下次編譯。

執行 `./tools/cli_tests.ps1` 可用獨立測試快取驗證改碼後的分析、連結設定還原、清理範圍與鎖定保護。`./tools/watch_tests.ps1` 會實際存檔、製造編譯錯誤再修正，確認監看可恢復並忽略 `dist` 輸出。

## 開發與驗證

在框架根目錄執行 `./dracula.ps1 check`、`./dracula.ps1 lint`、`./dracula.ps1 test`。加 `-Release` 可驗證最佳化建置。用 `./dracula.ps1 run` 或 `./dracula.ps1 run -Tray` 試兩個範例。`./dracula.ps1 preview` 用 Blood 離屏視窗產生 `dist/starter.png`。`./tools/scaffold_tests.ps1 -Build` 在 `dist/` 內建立兩個獨立 workspace，測試產生、編譯與同步衝突保護。

[既有專案接入指南](adoption.md) 整理了單筆與批次事件、選取還原、原生資料交換、文字換行、數值控制及轉場實例。
