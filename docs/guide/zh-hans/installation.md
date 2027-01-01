# 安装 CLI

> 在 Windows x64、搭载 Apple 芯片的 Mac 或 Linux x64 上用 Blood 0.0.30 构建原生 CLI。

安装 Git 和 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30)，并将两者加入 `PATH`。以下命令会从 `main` 构建 CLI，并安装模板、包和离线文档。请选择新目录，如果指定的目录已存在，安装就会停止。

## Windows x64

安装 Visual Studio Build Tools 的「使用 C++ 的桌面开发」工作负载、Windows SDK，以及包含 Clang 和 `lld-link` 的 LLVM。打开 **x64 Native Tools Command Prompt for VS**。

```text
git clone https://github.com/sinhong2011/dracula.git
cd dracula\cli
blood build dracula_cli.main --release --frozen -o ..\dracula.exe
cd ..
.\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI"
set "PATH=%LOCALAPPDATA%\DraculaCLI\bin;%PATH%"
cd ..
```

要在新终端使用 `dracula`，请在 Windows 设置中将 `%LOCALAPPDATA%\DraculaCLI\bin` 添加到用户 `Path`。

## 搭载 Apple 芯片的 Mac 和 Linux x64

在 macOS 上，如果尚未安装 Xcode Command Line Tools，请运行 `xcode-select --install`。在 Linux 上，请先[准备 Clang 19 或更高版本、wgpu-native 和桌面库](https://github.com/sinhong2011/dracula/blob/main/docs/linux.md)。

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula install --prefix "$HOME/.local/opt/dracula"
cd ..
export PATH="$HOME/.local/opt/dracula/bin:$PATH"
```

把 `export` 那一行加入 shell 配置文件，即可在新终端使用 CLI。

## 验证安装

```sh
dracula doctor
dracula docs --lang zh-Hans
dracula docs --skill
```

确认 `doctor` 找到 Blood 0.0.30。后两行分别显示本地组件索引和供 AI 编程助手使用的项目指南。接下来可以[创建第一个应用](https://sinhong2011.github.io/dracula/guide/zh-hans/first-app)或[接入现有项目](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)。

维护 [v0.5.0](https://github.com/sinhong2011/dracula/releases/tag/v0.5.0) 的应用时，请参阅该版本的说明。该版 CLI 尚未提供离线文档命令。
