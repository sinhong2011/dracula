# 安装 CLI

> 在 Windows x64、搭载 Apple 芯片的 Mac 或 Linux x64 上安装 Dracula v0.6.0，并升级 v0.5.0 项目。

安装 Git 和 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30)，并将两者加入 `PATH`。[v0.6.0 发行版](https://github.com/sinhong2011/dracula/releases/tag/v0.6.0)包含原生 CLI、14 个模板、包和离线文档。请在空目录中下载，并为 `--prefix` 指定尚未创建的安装目录。

## Windows x64

安装 Visual Studio C++ x64 生成工具、Windows SDK，以及包含 Clang 和 `lld-link` 的 LLVM。在**命令提示符**中运行以下命令。

```text
set "URL=https://github.com/sinhong2011/dracula/releases/download/v0.6.0"
set "KIT=dracula-0.6.0-windows-x64.zip"
curl.exe -fL "%URL%/%KIT%" -o "%KIT%"
curl.exe -fL "%URL%/%KIT%.sha256" -o "%KIT%.sha256"
certutil -hashfile "%KIT%" SHA256
type "%KIT%.sha256"
```

如果 `curl.exe` 下载失败，可以用浏览器将 [Windows 压缩包](https://github.com/sinhong2011/dracula/releases/download/v0.6.0/dracula-0.6.0-windows-x64.zip)和[校验文件](https://github.com/sinhong2011/dracula/releases/download/v0.6.0/dracula-0.6.0-windows-x64.zip.sha256)保存到同一个文件夹。在该文件夹中运行上面的 `set "KIT=dracula-0.6.0-windows-x64.zip"`、`certutil` 和 `type` 三行命令。

对比 `certutil` 输出的 64 位十六进制数字和校验文件的第一列。如果下载失败或两者不同，请停止安装。确认一致后，在同一窗口中继续。

```text
tar.exe -xf "%KIT%"
dracula\bin\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI\0.6.0"
set "PATH=%LOCALAPPDATA%\DraculaCLI\0.6.0\bin;%PATH%"
```

若要在新终端中使用 CLI，请在 Windows 设置中将 `%LOCALAPPDATA%\DraculaCLI\0.6.0\bin` 放在用户 `Path` 的最前面。

## 搭载 Apple 芯片的 Mac

如果尚未安装 Xcode Command Line Tools，请运行 `xcode-select --install`。校验失败时，以下命令会在解压前停止。

```sh
url=https://github.com/sinhong2011/dracula/releases/download/v0.6.0
kit=dracula-0.6.0-macos-arm64.tar.gz
curl -fL "$url/$kit" -o "$kit" &&
curl -fL "$url/$kit.sha256" -o "$kit.sha256" &&
shasum -a 256 -c "$kit.sha256" &&
tar -xzf "$kit" &&
./dracula/bin/dracula install --prefix "$HOME/.local/opt/dracula/0.6.0"
```

## Linux x64

先[准备 Clang 19 或更高版本、wgpu-native 29 和桌面库](https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/linux.md)，然后从指定版本的源码构建。

```sh
git clone --branch v0.6.0 --depth 1 https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
../dracula install --prefix "$HOME/.local/opt/dracula/0.6.0"
cd ../..
```

## 验证安装

在 macOS 和 Linux 上，先在当前终端运行以下命令。也可以将它添加到 shell 配置文件中，让新终端沿用。

```sh
export PATH="$HOME/.local/opt/dracula/0.6.0/bin:$PATH"
```

所有平台都请确认 CLI 显示 `Dracula 0.6.0`，且 `doctor` 找到 Blood 0.0.30。

```sh
dracula --version
dracula doctor
dracula docs --lang zh-Hans
dracula docs --skill
```

最后两行分别显示本地组件索引和 Dracula Skill。接下来可以[创建第一个应用](https://sinhong2011.github.io/dracula/guide/zh-hans/first-app)或[接入现有项目](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)。

## 从 v0.5.0 升级

按上面的步骤将新旧版本安装在不同目录。在 Windows 运行 `where dracula`，在 macOS 或 Linux 运行 `command -v dracula`，确认使用的是新版。项目通过测试前，请保留旧工具包。如需回退，请还原 `PATH`、项目版本和 Blood 工具链。

先保存项目更改。采用 [Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)的项目请更新 Git 标签。如果项目有 `dracula.lock`，请在 `workspace.blood` 中将 `toolchain` 设为 `"0.0.30"`，然后在工作区根目录运行以下命令。`dracula update` 会从当前 CLI 复制包。

```sh
dracula update
blood pkg update
blood pkg fetch
dracula skills install
dracula check
dracula test
```

如果命令提示文件已修改或丢失，请先停止并手动合并更改。检查 `package.lock` 中其他依赖的版本变化。`skills install` 会保留现有指引。详见[迁移指南](https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/blood-0.0.30.md)。
