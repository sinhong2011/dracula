# 安裝 CLI

> 在 Windows x64、Apple 晶片的 Mac 或 Linux x64 上安裝 Dracula v0.7.0，並升級 v0.6.0 專案。

安裝 Git 和 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30)，並將兩者加入 `PATH`。[v0.7.0 發行版](https://github.com/sinhong2011/dracula/releases/tag/v0.7.0)包含原生 CLI、14 個範本、套件和離線文件。請在空目錄中下載，並為 `--prefix` 指定尚未建立的安裝目錄。

## Windows x64

安裝 Visual Studio C++ x64 建置工具、Windows SDK，以及包含 Clang 和 `lld-link` 的 LLVM。在**命令提示字元**中執行以下指令。

```text
set "URL=https://github.com/sinhong2011/dracula/releases/download/v0.7.0"
set "KIT=dracula-0.7.0-windows-x64.zip"
curl.exe -fL "%URL%/%KIT%" -o "%KIT%"
curl.exe -fL "%URL%/%KIT%.sha256" -o "%KIT%.sha256"
certutil -hashfile "%KIT%" SHA256
type "%KIT%.sha256"
```

若 `curl.exe` 下載失敗，可用瀏覽器將 [Windows 壓縮檔](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip)和[校驗檔](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip.sha256)存入同一個資料夾。在該資料夾執行上方的 `set "KIT=dracula-0.7.0-windows-x64.zip"`、`certutil` 和 `type` 三行指令。

比對 `certutil` 輸出的 64 位十六進位數字和校驗檔的第一欄。若下載失敗或兩者不同，請停止安裝。確認一致後，在同一個視窗繼續。

```text
tar.exe -xf "%KIT%"
dracula\bin\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI\0.7.0"
set "PATH=%LOCALAPPDATA%\DraculaCLI\0.7.0\bin;%PATH%"
```

若要在新終端機使用 CLI，請在 Windows 設定中將 `%LOCALAPPDATA%\DraculaCLI\0.7.0\bin` 放在使用者 `Path` 的最前面。

## Apple 晶片的 Mac

若尚未安裝 Xcode Command Line Tools，請執行 `xcode-select --install`。若校驗失敗，以下指令會在解壓縮前停止。

```sh
url=https://github.com/sinhong2011/dracula/releases/download/v0.7.0
kit=dracula-0.7.0-macos-arm64.tar.gz
curl -fL "$url/$kit" -o "$kit" &&
curl -fL "$url/$kit.sha256" -o "$kit.sha256" &&
shasum -a 256 -c "$kit.sha256" &&
tar -xzf "$kit" &&
./dracula/bin/dracula install --prefix "$HOME/.local/opt/dracula/0.7.0"
```

## Linux x64

先[準備 Clang 19 以上版本、wgpu-native 29 和桌面函式庫](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/linux.md)，再從指定版本的原始碼建置。

```sh
git clone --branch v0.7.0 --depth 1 https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
../dracula install --prefix "$HOME/.local/opt/dracula/0.7.0"
cd ../..
```

## 驗證安裝

在 macOS 和 Linux 上，先在目前的終端機執行以下指令。也可以將它加入 shell 設定檔，讓新終端機沿用。

```sh
export PATH="$HOME/.local/opt/dracula/0.7.0/bin:$PATH"
```

所有平台都請確認 CLI 顯示 `Dracula 0.7.0`，且 `doctor` 找到 Blood 0.0.30。

```sh
dracula --version
dracula doctor
dracula docs --lang zh-Hant
dracula docs --skill
```

最後兩行分別顯示本機元件索引和 Dracula Skill。接著可以[建立第一個應用程式](https://sinhong2011.github.io/dracula/guide/zh-hant/first-app)或[接入現有專案](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)。

## 從 v0.6.0 升級

依照上方步驟將新舊版本安裝在不同目錄。在 Windows 執行 `where dracula`，在 macOS 或 Linux 執行 `command -v dracula`，確認使用的是新版。專案通過測試前，請保留舊工具包。如需回復，請還原 `PATH`、專案版本和 Blood 工具鏈。

先儲存專案變更。採用 [Git 依賴](https://sinhong2011.github.io/dracula/guide/zh-hant/package)的專案請更新 Git 標籤。若專案有 `dracula.lock`，請將 `workspace.blood` 中的 `toolchain` 設為 `"0.0.30"`，再於工作區根目錄執行以下指令。`dracula update` 會從目前的 CLI 複製套件。

```sh
dracula update
blood pkg update
blood pkg fetch
dracula skills install
dracula check
dracula test
```

若指令提示檔案已修改或遺失，請先停止並手動合併變更。檢查 `package.lock` 中其他依賴的版本變化。`skills install` 會保留現有指引。詳見[遷移指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/blood-0.0.30.md)。
