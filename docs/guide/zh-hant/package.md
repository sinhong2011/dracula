# 加入 Git 依賴

> 在 Blood 桌面應用程式中指定 Dracula v0.7.0，並用 package.lock 追蹤版本。

以下指令使用 Blood 0.0.30 和 Dracula v0.7.0。升級時，請在 `workspace.blood` 中將 `toolchain` 設為 `"0.0.30"`，並參閱[遷移指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/blood-0.0.30.md)。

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
blood pkg add github:sinhong2011/dracula@v0.7.0 --path=pkg/dracula --allow-ffi
blood check --frozen
```

檢查並一併提交 `package.blood` 和 `package.lock`。鎖定檔能讓其他開發者和 CI 使用相同版本。

## 升級

在 `package.blood` 修改 Git 標籤，再更新鎖定檔並執行原生測試。

```sh
blood pkg update
blood pkg fetch
blood test --engine native --frozen
```

[完整套件指南（英文）](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/package.md)提供套件宣告範例、計數器範例和 系統匣套件的安裝方式。
