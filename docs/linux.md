# Linux desktop development

The source checkout supports Linux x86_64. Build a native Blood app, embed it in a GTK 4 window or package it as a tarball and an optional Debian installer. This is a development branch feature. There is no Linux download for the published 0.5.0 release.

## Prepare Ubuntu 24.04

Use [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) for Linux x86_64, PowerShell 7, Clang 19 or later with C23 `#embed`, the desktop development headers and a Vulkan driver. The [Linux workflow](../.github/workflows/linux.yml) lists the complete build and test dependencies and verifies both upstream archives. Use a dedicated development environment if you need another version of WebGPU for other projects.

```sh
sudo apt-get install build-essential git curl unzip file pkg-config clang-19 lld-19 binutils \
  libfontconfig1-dev libfreetype-dev libharfbuzz-dev libdbus-1-dev libvulkan-dev \
  libwayland-dev libxcb1-dev libxcb-randr0-dev libxkbcommon-dev libgtk-4-dev \
  mesa-vulkan-drivers patchelf dpkg-dev desktop-file-utils
export BLOOD_CC=/usr/bin/clang-19 CC=/usr/bin/clang-19
export BLOOD_TOOLCHAIN=local
export BLOOD_EXE="$(command -v blood)"
```

Make `clang` on PATH point to the selected compiler. GTK 4.14 development files are needed to compile the GTK example. A standalone app uses Blood's own Wayland/X11 backend. To display Chinese, install a system font with Chinese coverage, such as Ubuntu's `fonts-noto-cjk`. See [system fonts](system-fonts.md).

Blood checks native headers against system include paths. Use the matching [wgpu-native 29.0.1.1](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1) x86_64 release. The following commands stage and verify the download before installing the headers and library. They affect `/usr/local`. Skip installation if these exact files are already present.

```sh
(
  set -eu
  cd "$(mktemp -d)"
  curl -fsSL --retry 3 https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip -o wgpu.zip
  echo '95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a  wgpu.zip' | sha256sum -c -
  unzip -q wgpu.zip
  sudo install -d /usr/local/include/webgpu /usr/local/lib
  sudo install -m 644 include/webgpu/*.h /usr/local/include/webgpu/
  sudo install -m 755 lib/libwgpu_native.so /usr/local/lib/
  sudo ldconfig
)
```

## Build the CLI from source

Start in the repository. This creates a local installation and adds it to the current shell. The compiler and PowerShell remain external dependencies.

```sh
pwsh -NoProfile -File dracula.ps1 doctor
pwsh -NoProfile -File dracula.ps1 fetch
pwsh -NoProfile -File tools/bundle.ps1
version=$(cat VERSION)
sh install.sh --archive "dist/dracula-$version-linux-x64.tar.gz" --version "$version" --no-path
export PATH="$HOME/.local/share/dracula/bin:$PATH"
dracula new "../Counter Desk" --template embed
cd "../Counter Desk"
dracula test
dracula run
```

Close the standalone counter, then run `dracula embed --release` to generate the [GTK host SDK](embedding.md#run-the-linux-host). To inspect incremental costs, run `dracula build --profile`. If the renderer import check fails, confirm the WebGPU headers and library are visible to the compiler and recompile the affected native objects. The check prevents a linked UI stub from being mistaken for a working app.

## Package and install

From the generated project, run `dracula package` for the tarball or `dracula package --installer` for both outputs. The CLI creates adjacent SHA-256 files. By default the desktop ID is derived from the directory name. Set `DRACULA_BUNDLE_ID` to a stable ASCII reverse-DNS identifier before packaging if the title has no ASCII letters or digits, or if you need your own namespace.

```sh
dracula package --installer
cd dist
sha256sum -c "Counter Desk-0.1.0-linux-x64.tar.gz.sha256"
tar -xzf "Counter Desk-0.1.0-linux-x64.tar.gz"
./app.dracula.counter-desk/bin/app.dracula.counter-desk
```

- **Portable archive.** Run directly or execute `./app.dracula.counter-desk/install.sh` to create a launcher and desktop entry under `$HOME/.local`. Use `--prefix "/absolute/path"` for an isolated installation. The script refuses existing app, launcher or desktop-entry paths. It does not upgrade them in place.
- **Debian installer.** Inspect with `dpkg-deb --info "Counter Desk-0.1.0-linux-x64.deb"`. Use a compatible Debian-based system to install it. The package declares detected shared dependencies and the Vulkan loader. Its executable lives under `/usr/lib/<id>/bin` and a symlink exposes it in `/usr/bin`.
- **Runtime.** The packages include the pinned wgpu-native library and its MIT notice. The executable resolves `libwgpu_native.so` via `$ORIGIN/../lib`. Keep that directory structure intact. The target still needs a display server, system fonts, compatible system libraries and a Vulkan driver. A build made on Ubuntu 24.04 can require a newer glibc than older Linux distributions provide.

## Verification and boundaries

[Linux CI](../tools/linux-ci.ps1) runs the installed toolkit, tests the GTK host in a relocated directory and launches both the per-user installation and the extracted Debian payload. The [window test](../tools/linux_window_test.py) starts its own private Xvfb, finds the new process's window and sends four clicks. It checks the glyphs change and return to zero, then requests a normal close.

```sh
sudo apt-get install xvfb xauth x11-xkb-utils python3-xlib libxtst6 fonts-noto-cjk
GDK_BACKEND=x11 GSK_RENDERER=cairo xvfb-run -a pwsh -NoProfile -File tools/linux-ci.ps1
```

Local verification used Ubuntu 24.04 under WSL2, WSLg Wayland, Xvfb and Mesa software rendering. We did not install a package into the system database or verify hardware acceleration on physical Linux. The Linux WebView, tray, signed updates, RPM and Arch packaging remain outside this implementation. Native embedding does not grant generated HTML access to the host.
