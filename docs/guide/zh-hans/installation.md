# 安装 CLI

> 在 Windows x64 或搭载 Apple 芯片的 Mac 上设置 Dracula v0.5.0 和 Blood 0.0.26。

两个平台都需要 [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26)、Git 和 PowerShell 7。请确认能通过 `PATH` 找到 `blood`，或将环境变量 `BLOOD_EXE` 设为编译器的完整路径。

## Windows x64

安装 Visual Studio Build Tools，勾选「使用 C++ 的桌面开发」和 Windows SDK。安装 LLVM 时，请一并安装 Clang 和 `lld-link`。在 PowerShell 7 中运行以下命令。

```powershell
Invoke-WebRequest https://github.com/sinhong2011/dracula/releases/download/v0.5.0/install.ps1 -OutFile install.ps1
./install.ps1
```

安装后打开新终端，让更新后的 `PATH` 生效。

## macOS（Apple 芯片）

如果尚未安装 Xcode Command Line Tools，请先运行 `xcode-select --install`。接着在终端中运行安装程序，将 CLI 添加到当前 shell 的 `PATH`。

```sh
curl -fL https://github.com/sinhong2011/dracula/releases/download/v0.5.0/install.sh -o install.sh
sh ./install.sh
export PATH="$HOME/.local/bin:$PATH"
```

将最后一行加入 shell 配置文件，以后打开终端就能直接使用 `dracula`。

## 验证安装

```sh
dracula --version
dracula doctor
```

第一个命令应显示 `Dracula 0.5.0`。第二个命令会检查编译器、Git 和平台工具。如果看到 `[fix]`，请按提示修复并再次运行 `dracula doctor`。看到 `Ready` 后，就可以[创建第一个应用](https://sinhong2011.github.io/dracula/guide/zh-hans/first-app)。
