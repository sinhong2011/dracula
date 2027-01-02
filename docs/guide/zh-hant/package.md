# 加入 Git 依賴

> 在 Blood 桌面應用程式中鎖定 Dracula 的 Git 版本，並用 package.lock 追蹤更新。

使用 Blood 0.0.30 直接從 Git 引用時，請指定 [72b3833](https://github.com/sinhong2011/dracula/commit/72b38338afcd1ce13d7ec2d7e9a317c7af54e70b) 或更新的版本。這個提交修正了 Windows 使用 Clang 21 時的連結錯誤和[啟動事件套件的權限問題](https://sinhong2011.github.io/dracula/guide/zh-hant/desktop-services)。使用 v0.7.0 CLI 套件的專案不需調整。升級時，請在 `workspace.blood` 中將 `toolchain` 設為 `"0.0.30"`，並參閱[遷移指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/blood-0.0.30.md)。

這種做法讓 Blood 自動取得 Dracula。若想將框架原始碼放在工作區，請改用 [CLI 接入現有專案](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)。同時使用兩種方式會產生兩個名為 `dracula` 的套件。

## 檢查原生權限

Blood 0.0.30 會檢查應用程式呼叫原生程式碼和接收回呼的權限。在 `package.blood` 的 `deps` 中合併以下項目，並保留原有權限。

```blood
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## 加入 Dracula

在 `package.blood` 所在的目錄執行以下指令。

```sh
blood pkg add github:sinhong2011/dracula@72b38338afcd1ce13d7ec2d7e9a317c7af54e70b --path=pkg/dracula --allow-ffi
blood check --frozen
```

檢查並一併提交 `package.blood` 和 `package.lock`。鎖定檔能讓其他開發者和 CI 使用相同版本。

## 升級

在 `package.blood` 修改 Git 版本，再更新鎖定檔並執行原生測試。

```sh
blood pkg update
blood pkg fetch
blood test --engine native --frozen
```

[完整套件指南（英文）](https://github.com/sinhong2011/dracula/blob/main/docs/package.md)提供套件宣告範例、計數器範例和 系統匣套件的安裝方式。
