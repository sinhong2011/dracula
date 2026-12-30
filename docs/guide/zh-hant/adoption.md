# 接入現有專案

> 將 Dracula 原始碼加入工作區，保留原有的建置腳本和事件迴圈。

用 `adopt` 將框架原始碼和應用程式放在一起。若希望由 Blood 下載框架，請改用 [Git 依賴](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## 準備工作區

以下範例使用 PowerShell 7 和 Blood 0.0.26。將 `MyApp` 和 Dracula 原始碼目錄放在同一層，確認 `MyApp` 根目錄下有 `workspace.blood` 和 `package.blood`。

在 `workspace.blood` 保留既有成員，加入 `pkg/dracula`。若原本只有根套件，設定如下。

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.26"
}
```

將以下項目合併到 `package.blood` 的 `deps`。已宣告的套件只需補齊權限，避免重複加入。

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## 複製與驗證

在 **Dracula 根目錄** 執行一次以下指令。

```powershell
./dracula.ps1 adopt ../MyApp
```

CLI 會將原始碼複製到 `pkg/dracula`，並把檔案雜湊值記錄在 `dracula.lock`。若任一項已存在，指令就會停止。先照原有流程建置原生依賴，再切換到應用程式目錄執行檢查。

```powershell
Set-Location -LiteralPath ../MyApp
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

執行原有的發行建置。檢查並一併提交工作區和套件宣告、複製的原始碼、`package.lock` 和 `dracula.lock`。

## 更新本機副本

將 Dracula 切換到目標版本，再從 Dracula 根目錄執行以下指令。

```powershell
./dracula.ps1 sync ../MyApp
```

若 `sync` 偵測到本機修改，請先比對差異再重試。更新後重新執行上述檢查。[完整接入指南](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.md)也介紹了系統匣選單、鍵盤焦點和自訂事件迴圈的整合方式。
