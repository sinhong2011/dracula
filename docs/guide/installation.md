# Install the CLI

> Build the native CLI with Blood 0.0.30 on Windows x64, Apple silicon or Linux x64.

Install Git and [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30). Put both on `PATH`. The commands below build the CLI from `main` and install a copy of its templates, packages and offline documentation. Choose a new installation directory. The CLI stops if that directory already exists.

## Windows x64

Install Visual Studio Build Tools with **Desktop development with C++**, the Windows SDK and LLVM with Clang and `lld-link`. Open **x64 Native Tools Command Prompt for VS**.

```text
git clone https://github.com/sinhong2011/dracula.git
cd dracula\cli
blood build dracula_cli.main --release --frozen -o ..\dracula.exe
cd ..
.\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI"
set "PATH=%LOCALAPPDATA%\DraculaCLI\bin;%PATH%"
cd ..
```

To use `dracula` in new terminals, add `%LOCALAPPDATA%\DraculaCLI\bin` to your user `Path` in Windows settings.

## macOS on Apple silicon and Linux x64

On macOS, install Xcode Command Line Tools with `xcode-select --install` if needed. On Linux, first [prepare Clang 19+, wgpu-native and desktop libraries](https://github.com/sinhong2011/dracula/blob/main/docs/linux.md).

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula install --prefix "$HOME/.local/opt/dracula"
cd ..
export PATH="$HOME/.local/opt/dracula/bin:$PATH"
```

Add the `export` line to your shell profile to make the CLI available in new terminals.

## Verify the installation

```sh
dracula doctor
dracula docs
dracula docs --skill
```

Check that `doctor` finds Blood 0.0.30. The next two commands display the local component index and project instructions for coding agents. [Build your first app](https://sinhong2011.github.io/dracula/guide/first-app) or [add Dracula to an existing app](https://sinhong2011.github.io/dracula/guide/adoption).

Maintaining an app on [v0.5.0](https://github.com/sinhong2011/dracula/releases/tag/v0.5.0)? Use that release’s instructions. Its CLI predates the offline documentation commands.
