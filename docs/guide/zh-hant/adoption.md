# 接入現有專案

> 將 Dracula 原始碼加入工作區，保留原有的建置腳本和事件迴圈。

使用[原生 v0.7.0 CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 和 Blood 0.0.30，將 Dracula 原始碼複製到工作區。若希望讓 Blood 透過 `package.lock` 管理版本，請參閱 [Git 依賴指南](https://sinhong2011.github.io/dracula/guide/zh-hant/package)。

## 準備工作區

在應用程式根目錄開啟終端機，確認該目錄下有 `workspace.blood` 和 `package.blood`。下方指令中的 `.` 代表目前目錄。

在 `workspace.blood` 保留既有成員，加入 `pkg/dracula`。若原本只有根套件，設定如下。

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.30"
}
```

將以下項目合併到 `package.blood` 的 `deps`。已宣告的套件只需補齊權限，避免重複加入。

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## 複製與驗證

在應用程式根目錄執行一次 `adopt`。

```sh
dracula adopt .
```

CLI 會將原始碼複製到 `pkg/dracula`，並把檔案雜湊值記錄在 `dracula.lock`。若任一項已存在，指令就會停止。照原有流程建置原生依賴，再於相同目錄執行檢查。

```sh
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

執行原有的發行建置。檢查並一併提交工作區和套件宣告、複製的原始碼、`package.lock` 和 `dracula.lock`。

## 加入 AI 程式設計助理指引

若需要 `.agents/skills/dracula/SKILL.md` 和 `llms.txt`，可執行以下指令。已有同名檔案時會保留原內容。執行 `dracula docs --full` 可查看完整離線參考。

```sh
dracula skills install
```

## 更新本機副本

安裝目標版本的 CLI，再於應用程式根目錄執行以下指令。`sync` 會使用該版 CLI 隨附的原始碼。

```sh
dracula sync .
```

若 `sync` 偵測到本機修改，請先比對差異再重試。更新後重新執行上述檢查。[完整接入指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/adoption.md)也介紹了系統匣選單、鍵盤焦點和自訂事件迴圈的整合方式。
