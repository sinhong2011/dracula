# Install the CLI

> Install Dracula v0.6.0 on Windows x64, Apple silicon or Linux x64 and upgrade a v0.5.0 project.

Install Git and [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) on `PATH`. The [v0.6.0 release](https://github.com/sinhong2011/dracula/releases/tag/v0.6.0) includes the native CLI, 14 templates, packages and offline documentation. Start in an empty download directory. The `--prefix` destination must be a new directory.

## Windows x64

Install the Visual Studio C++ x64 Build Tools, Windows SDK and LLVM with Clang and `lld-link`. Run these commands in **Command Prompt**.

```text
set "URL=https://github.com/sinhong2011/dracula/releases/download/v0.6.0"
set "KIT=dracula-0.6.0-windows-x64.zip"
curl.exe -fL "%URL%/%KIT%" -o "%KIT%"
curl.exe -fL "%URL%/%KIT%.sha256" -o "%KIT%.sha256"
certutil -hashfile "%KIT%" SHA256
type "%KIT%.sha256"
```

If `curl.exe` cannot download the files, save the [Windows ZIP](https://github.com/sinhong2011/dracula/releases/download/v0.6.0/dracula-0.6.0-windows-x64.zip) and [checksum](https://github.com/sinhong2011/dracula/releases/download/v0.6.0/dracula-0.6.0-windows-x64.zip.sha256) in the same folder using your browser. Run the `set "KIT=dracula-0.6.0-windows-x64.zip"`, `certutil` and `type` lines above in that folder.

Compare the 64 hexadecimal digits from `certutil` with the first field in the checksum file. Stop if either download failed or the digests differ. If they match, continue in the same window.

```text
tar.exe -xf "%KIT%"
dracula\bin\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI\0.6.0"
set "PATH=%LOCALAPPDATA%\DraculaCLI\0.6.0\bin;%PATH%"
```

For future sessions, put `%LOCALAPPDATA%\DraculaCLI\0.6.0\bin` first in your user `Path` in Windows settings.

## macOS on Apple silicon

Install Xcode Command Line Tools with `xcode-select --install` if needed. The command chain stops before extraction if verification fails.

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

[Prepare Clang 19+, wgpu-native 29 and the desktop libraries](https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/linux.md), then build the tagged source.

```sh
git clone --branch v0.6.0 --depth 1 https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
../dracula install --prefix "$HOME/.local/opt/dracula/0.6.0"
cd ../..
```

## Verify the installation

On macOS and Linux, run this line in the current terminal and add it to your shell profile for future sessions.

```sh
export PATH="$HOME/.local/opt/dracula/0.6.0/bin:$PATH"
```

On every platform, confirm that the active CLI prints `Dracula 0.6.0` and `doctor` finds Blood 0.0.30.

```sh
dracula --version
dracula doctor
dracula docs
dracula docs --skill
```

The final two commands show the local component index and the Dracula Skill. [Build your first app](https://sinhong2011.github.io/dracula/guide/first-app) or [add Dracula to a workspace](https://sinhong2011.github.io/dracula/guide/adoption).

## Upgrade from v0.5.0

Follow the installation steps above to keep both versions side by side. Check `where dracula` on Windows or `command -v dracula` on macOS and Linux. Keep the previous kit until your app passes its tests. To roll back, restore the previous `PATH`, project revision and Blood toolchain.

Save your project changes first. For a [Git dependency](https://sinhong2011.github.io/dracula/guide/package), update the tag there. In an app with `dracula.lock`, set `toolchain: "0.0.30"` in `workspace.blood` and run the following from the workspace root. `dracula update` copies packages from the selected CLI.

```sh
dracula update
blood pkg update
blood pkg fetch
dracula skills install
dracula check
dracula test
```

If a command reports edited or missing files, stop and merge your changes before retrying. Review `package.lock` for other dependency updates. `skills install` preserves existing instructions. See the [migration guide](https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/blood-0.0.30.md).
