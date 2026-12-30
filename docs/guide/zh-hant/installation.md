# 安裝 CLI

> 在 Windows x64 或 Apple 晶片的 Mac 上設定 Dracula v0.5.0 和 Blood 0.0.26。

兩個平台都需要 [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26)、Git 和 PowerShell 7。請確認能從 `PATH` 找到 `blood`，或將環境變數 `BLOOD_EXE` 設為編譯器的完整路徑。

## Windows x64

安裝 Visual Studio Build Tools，勾選「使用 C++ 的桌面開發」和 Windows SDK。安裝 LLVM 時，請一併安裝 Clang 和 `lld-link`。在 PowerShell 7 執行以下指令。

```powershell
Invoke-WebRequest https://github.com/sinhong2011/dracula/releases/download/v0.5.0/install.ps1 -OutFile install.ps1
./install.ps1
```

安裝後開啟新的終端機，讓更新後的 `PATH` 生效。

## macOS（Apple 晶片）

若尚未安裝 Xcode Command Line Tools，先執行 `xcode-select --install`。接著在終端機執行安裝程式，將 CLI 加入目前 shell 的 `PATH`。

```sh
curl -fL https://github.com/sinhong2011/dracula/releases/download/v0.5.0/install.sh -o install.sh
sh ./install.sh
export PATH="$HOME/.local/bin:$PATH"
```

將最後一行加入 shell 設定檔，之後開啟終端機就能直接使用 `dracula`。

## 確認安裝結果

```sh
dracula --version
dracula doctor
```

第一個指令應該會顯示 `Dracula 0.5.0`。第二個指令會檢查編譯器、Git 和平台工具。若看到 `[fix]`，請依照提示修正後再執行 `dracula doctor`。看到 `Ready` 後，就可以[建立第一個應用程式](https://sinhong2011.github.io/dracula/guide/zh-hant/first-app)。
