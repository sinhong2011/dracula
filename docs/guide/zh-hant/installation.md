# 安裝 CLI

> 在 Windows x64、Apple 晶片的 Mac 或 Linux x64 上使用 Blood 0.0.30 建置原生 CLI。

安裝 Git 和 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30)，並將兩者加入 `PATH`。以下指令會從 `main` 建置 CLI，並安裝範本、套件和離線文件。請選擇新目錄，若指定的目錄已存在，安裝就會停止。

## Windows x64

安裝 Visual Studio Build Tools 的「使用 C++ 的桌面開發」工作負載、Windows SDK，以及包含 Clang 和 `lld-link` 的 LLVM。開啟 **x64 Native Tools Command Prompt for VS**。

```text
git clone https://github.com/sinhong2011/dracula.git
cd dracula\cli
blood build dracula_cli.main --release --frozen -o ..\dracula.exe
cd ..
.\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI"
set "PATH=%LOCALAPPDATA%\DraculaCLI\bin;%PATH%"
cd ..
```

如要在新終端機使用 `dracula`，請在 Windows 設定中將 `%LOCALAPPDATA%\DraculaCLI\bin` 加入使用者的 `Path`。

## Apple 晶片的 Mac 與 Linux x64

在 macOS 上，若尚未安裝 Xcode Command Line Tools，請執行 `xcode-select --install`。在 Linux 上，請先[準備 Clang 19 以上版本、wgpu-native 和桌面函式庫](https://github.com/sinhong2011/dracula/blob/main/docs/linux.md)。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula install --prefix "$HOME/.local/opt/dracula"
cd ..
export PATH="$HOME/.local/opt/dracula/bin:$PATH"
```

將 `export` 那行加入 shell 設定檔，即可在新終端機使用 CLI。

## 驗證安裝

```sh
dracula doctor
dracula docs --lang zh-Hant
dracula docs --skill
```

確認 `doctor` 找到 Blood 0.0.30。後兩行分別顯示本機元件索引和給 AI 程式設計助理的專案指引。接著可以[建立第一個應用程式](https://sinhong2011.github.io/dracula/guide/zh-hant/first-app)或[接入現有專案](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)。

若要維護 [v0.5.0](https://github.com/sinhong2011/dracula/releases/tag/v0.5.0) 的應用程式，請參閱該版本的說明。該版 CLI 尚未提供離線文件指令。
