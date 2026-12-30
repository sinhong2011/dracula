# 在既有 Blood 桌面專案中使用 Dracula

[回到 README](../README.md) · [繁體中文指南](guide.zh-Hant.md)

用 `adopt` 把 Dracula 的原始碼加入現有專案，保留原來的建置腳本、視窗和事件迴圈。建議先換掉一個畫面的共用邏輯，例如設定頁的語言切換。驗證鍵盤輸入、動效和原生選單後，再逐步擴大範圍。

## 1. 設定工作區與依賴

以下假設 Dracula 和既有專案 `MyApp` 位於同一個目錄下，使用 PowerShell 7 和 Blood 0.0.26。先確認專案原有的建置和測試可以通過。

`adopt` 需要 `MyApp/package.blood` 與 `MyApp/workspace.blood` 位於同一層。若應用程式是工作區下的子套件，請手動複製 [pkg/dracula](../pkg/dracula) 到工作區，加入對應成員並自行維護套件版本。

在 `MyApp/workspace.blood` 保留既有成員，加入 `pkg/dracula`。若原本只有根套件，將工具鏈設定移至新建的工作區檔案，並以 `"."` 指向原套件。

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.26"
}
```

將下列依賴合併到 `MyApp/package.blood` 的 `deps`。若已宣告 `ui` 或 `ui.app`，在原項目補齊所需的 FFI 和回呼權限，保留其他設定。完整範例見 [starter/package.blood](../examples/starter/package.blood)。

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

若要使用 Windows 系統匣或 macOS 選單列外掛，另加工作區成員 `pkg/dracula_tray` 和 [traydemo/package.blood](../examples/traydemo/package.blood) 中的 `dracula.tray` 依賴，下一步使用 `-Tray`。若已有自訂原生選單，可沿用原有實作。

## 2. 安裝並驗證

在 **Dracula 根目錄** 執行一次。若要安裝系統匣外掛，請在這條指令末尾加上 `-Tray`。

```powershell
./dracula.ps1 adopt ../MyApp
```

這會新增 `pkg/dracula/`、選用的 `pkg/dracula_tray/` 和記錄來源檔雜湊的 `dracula.lock`。若已有同名套件或 `dracula.lock`，指令會停止。`adopt` 保留原本的建置腳本、套件宣告和 `package.lock`。

進入 **MyApp 根目錄**，更新 Blood 依賴並檢查 `package.lock` 的差異。若應用程式依賴 Rust 靜態庫等原生元件，請先執行原有的原生建置步驟。

```powershell
Set-Location -LiteralPath ../MyApp
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

再執行原有的發行建置。若腳本另建渲染器工作副本，記得一起複製 Dracula，讓應用程式和框架共用同一份 UI 套件。將工作區、套件宣告、Dracula 原始碼、`dracula.lock` 和 `package.lock` 一起提交。

## 3. 先整合一項功能

### 語言切換與原生選單

用 [locale](../pkg/dracula/i18n.blood) 解析系統或使用者偏好的語言標籤，在應用程式狀態保留 `dracula.Locale`。呼叫 `tr` 時依序傳入英文、繁中、簡中，缺少的翻譯會回退到英文。

```blood
let lang = dracula.locale("zh-TW")
let title = dracula.tr(lang, "Settings", "設定", "设置")
let template = dracula.tr(lang, "{0} of {1}", "共 {1} 項，第 {0} 項", "共 {1} 项，第 {0} 项")
let status = dracula.format_text(template, ["2", "9"])
```

這段程式會得到「設定」和「共 9 項，第 2 項」。`format_text` 允許譯者調換參數順序，插入的值不會再解析。內建文案與使用者輸入應分開儲存，參考 [starter 的待辦清單](../examples/starter/main.blood)。

切換時用 `dracula.locale_tag(lang)` 取得 `en`、`zh-Hant` 或 `zh-Hans` 供應用程式儲存。原生選單、工具提示和通知應使用同一個語言設定，更新標題時保留命令 ID。測試時在選單開啟、視窗收起及重新啟動後分別檢查語言和未送出的輸入。

[系統匣外掛](../pkg/dracula_tray/tray.blood) 在 Windows 的每個 UI 執行緒支援一個圖示。macOS 需在主執行緒操作，隱藏視窗後仍須執行 AppKit 事件迴圈。在同一執行緒呼叫 `open`、`poll`、`close`，視窗收起後仍要輪詢。標籤長度為 1 到 127 個 UTF-16 編碼單元，且不可含 NUL。若語言變更，先關閉圖示，再用新標籤重新註冊。僅在 `open` 成功時允許收起視窗，註冊失敗時要讓使用者能回到主視窗。點選圖示可還原視窗，按右鍵可開啟選單。macOS 也支援按住 Control 點選。

### 頁面轉場與輸入焦點

用 [transition](../pkg/dracula/motion.blood) 為現有樣式加上動效，或用 `animated` 直接向 `ui.View` 登記樣式。

- 開關和按鈕使用 `.Control`，保留控制項識別碼，讓狀態變化平順過渡。
- 切換頁面、面板或彈出視窗時，分別使用 `.Navigation`、`.Pane`、`.Popup`。只在切換內容時改變容器識別碼，避免打字或更新計時器時重播進場動畫。
- 如果新面板要立即接受輸入，使用 `dracula.transition(base, .Pane, true)`，保留位移並略過淡入。Blood 無法讓完全透明的控制項取得焦點。開啟完整動效後，在第一次 `Tick` 前嘗試輸入，並確認關閉面板後焦點回到原控制項。

## 4. 按應用程式類型選擇整合方式

### 保留網路監視器的自訂事件迴圈

原生宿主可以繼續處理計時器、網路取樣與系統匣命令。每輪處理完這些工作後，呼叫 [Pump.turn](../pkg/dracula/pump.blood) 提交畫面並輪詢輸入。以下片段沿用既有的 `win`、`scene`、`s`、`draw` 和 `on`，假設 `s.hidden` 記錄視窗可見狀態，`s.busy` 表示正在取樣。

```blood
let pump = dracula.Pump.new()
loop {
    let turn = dracula.Turn {
        hidden: s.hidden
        idle_ms: if s.busy { 50u64 } else { 500u64 }
    }
    if !pump.turn(mut win, mut scene, mut s, draw,
        { mut state, move msg, move cmds => on(mut state, move msg, move cmds) },
        turn) { break }
}
```

`idle_ms` 是下一次檢查原生狀態前的最長等待時間。收到「顯示視窗」命令時，在該輪設定 `hidden: false` 和 `raise: true`。`Pump.new()` 每次最多讀取 32 筆事件。若要在繪製與提交之間還原焦點或捲動位置，可分開呼叫 `pump.present` 和 `pump.poll`，並自行管理視窗可見狀態。

### 在顯示器控制面板加入滑桿和分段選項

[percent_slider](../pkg/dracula/adjust.blood) 使用 0 到 100 的整數值。`.Set` 處理鍵盤調整，`.Drag` 同時傳回百分比和 `live`。把 `live` 傳給下一次繪製，拖曳結束、取消或換頁時清除它。啟用 `wheel` 後，由應用程式將 `.Wheel` 的位移換算為各裝置的刻度。

用 `segmented` 顯示旋轉角度或調整幅度時，標籤與整數值的數量必須一致。`hover_style` 與按鈕共用同一個 key，讓懸停效果與點擊範圍一致。

### 在密碼保管庫中按順序處理輸入與選取

使用 `dracula.Pump.ordered()` 逐筆讀取事件。在 `poll` 成功後先同步選取，再檢查 `pump.event`。預設略過 Blood 已處理的按鍵。只有原生宿主需要判斷這些按鍵是否也屬於全域快捷鍵時，才使用 `dracula.Pump.ordered(.IncludeHandled)`。兩種模式都會略過輸入法組字中的快捷鍵。

[step_restored](../pkg/dracula/scene.blood) 在掛載新控制項後呼叫焦點與捲動還原函式。若函式回傳 `true`，提交前會再排版一次。[edit_span](../pkg/dracula/editing.blood) 檢查版本、唯讀狀態、UTF-8 邊界和刪除方向。替換範圍以位元組計算，密碼遮罩的位置換算、復原和資料清除由應用程式處理。

### 為語言閱讀器設定查詞浮窗和文字換行

用 [Window.spec](../pkg/dracula/app.blood) 將主視窗設定帶入原有的 `ui.app.Runner`。浮窗可沿用相同設定，改用適合的 `kind`，只在有查詢結果時顯示。讓兩個視窗都遵循系統的動效偏好。開關浮窗的測試見 [windows_tests.blood](../pkg/dracula/windows_tests.blood)。

先量出每個單字和標點的寬度，再交給 [wrap_rows](../pkg/dracula/layout.blood)。標點設 `break_before: false`，新段設 `newline: true`。依回傳的每行起訖索引繪製單字，保留各自的點擊處理。用 [fit_font 和 styled_field](../pkg/dracula/kit.blood) 截斷過長的文字及設定輸入框外觀。

## 從 Rust 或 C 讀取文字

[read_utf8](../pkg/dracula/native.blood) 在配置記憶體前檢查容量上限。假設專案已宣告原生服務 `Host`，提供查詢標籤長度和填寫緩衝區的函式，且長度 0 代表空字串。

```blood
fn read_label(id: u64, limit: u64) -> Option<str> needs { Host } {
    let n = Host.label_size(id)
    if n == 0 { return .Some("") }
    dracula.read_utf8(n, limit) { mut out => Host.label(id, mut out) }
}
```

原生函式必須遵守緩衝區容量，回傳實際寫入的 UTF-8 位元組數，扣除結尾 NUL。超過配置上限、回傳長度大於容量或 UTF-8 無效時，結果為 `.None`。固定容量且以負值表示失敗的 C 函式可用 `read_fixed_utf8`。原生函式若無聲截斷文字，框架無法判斷資料是否完整。

## 日後更新

在 **Dracula 根目錄** 執行同步。指令會從 `dracula.lock` 判斷要同步哪些選用套件，讓系統匣、WebView、檔案監看和核心的外掛介面保持一致。

```powershell
./dracula.ps1 sync ../MyApp
```

使用 `main` 分支時，接入後可從框架目錄執行 `./dracula.ps1 add watch --project ../MyApp` 或 `./dracula.ps1 add web --project ../MyApp` 加入[原生服務](services.md)。指令會更新工作區和應用程式的套件宣告。

`sync` 只更新框架套件和 `dracula.lock`。如果偵測到本機修改或已刪除的來源檔，請先手動比對差異再同步。若框架依賴改變，回到應用程式目錄執行 `blood pkg lock` 並審查 `package.lock`，再重跑第 2 步的檢查與測試。已快取所有依賴時，可使用 `blood pkg lock --offline`。
