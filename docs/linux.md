# Linux desktop development

The source checkout supports Linux x86_64. Build a native Blood app, embed it in a GTK 4 window or package it as a tarball and an optional Debian installer. This is a development branch feature. There is no Linux download for the published 0.5.0 release.

## Prepare Ubuntu 24.04

Use [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) for Linux x86_64, Clang 19 or later with C23 `#embed`, the desktop development headers and a Vulkan driver. The [Linux workflow](../.github/workflows/linux.yml) lists the complete build and test dependencies and verifies both upstream archives. Use a dedicated development environment if you need another version of WebGPU for other projects.

```sh
sudo apt-get install build-essential git curl unzip file pkg-config clang-19 lld-19 binutils \
  libfontconfig1-dev libfreetype-dev libharfbuzz-dev libdbus-1-dev libvulkan-dev \
  libwayland-dev libxcb1-dev libxcb-randr0-dev libxkbcommon-dev libgtk-4-dev \
  mesa-vulkan-drivers patchelf dpkg-dev desktop-file-utils libsqlite3-dev
export BLOOD_CC=/usr/bin/clang-19 CC=/usr/bin/clang-19
export BLOOD_TOOLCHAIN=local
export BLOOD_EXE="$(command -v blood)"
```

Make `clang` on PATH point to the selected compiler. GTK 4.14 development files are needed to compile the GTK example. A native app using `dracula.run` uses Blood's own Wayland/X11 backend. To display Chinese, install a system font with Chinese coverage, such as Ubuntu's `fonts-noto-cjk`. See [system fonts](system-fonts.md).

Install `libsqlite3-dev` for the [SQLite plugin](sqlite.md) and full workspace tests. An app without the plugin needs no SQLite headers.

For applications with web content, install [WebKitGTK](https://webkitgtk.org/) before compiling. Check for the GTK 4 API named `webkitgtk-6.0` and WebKitGTK version 2.42 or later.

```sh
sudo apt-get install libwebkitgtk-6.0-dev bubblewrap xdg-dbus-proxy
pkg-config --modversion gtk4 webkitgtk-6.0
```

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

Build the [native CLI](blood-0.0.30.md) in the checkout. Choose a new installation directory. The CLI refuses to overwrite an existing prefix. Keep Blood and Clang available on PATH.

```sh
cd cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula doctor
./dracula fetch
./dracula install --prefix "$HOME/.local/share/dracula"
export PATH="$HOME/.local/share/dracula/bin:$PATH"
dracula new "../Counter Desk" --template embed
cd "../Counter Desk"
dracula test
dracula run
```

Close the standalone counter, then run `dracula embed --release` to generate the [GTK host SDK](embedding.md#run-the-linux-host). To inspect incremental costs, run `dracula build --profile`. If the renderer import check fails, confirm the WebGPU headers and library are visible to the compiler and recompile the affected native objects. The check prevents a linked UI stub from being mistaken for a working app.

## Run WebUI in a GTK window

With the local CLI on PATH, start in a directory where you can create two projects. Close the counter to run the second example.

```sh
dracula new SharedCounter --template bridge --run
dracula new VisualReplies --template hybrid --run
```

- In the [shared counter](bridge.md#run-the-example), click **+1 from Blood** and **+1 from web**. Both numbers should advance together, including after you resize the window. [View the counter](images/bridge-linux.png).
- In the [hybrid reply](genui.md#run-the-example), choose **Compare with last week**. The five daily bars become two weekly bars. Choose **Show daily totals** to switch back. [View the daily chart](images/hybrid-linux.png).

Both examples use the [WebUI runner](../pkg/dracula_web/desktop.blood). GTK owns one top-level window. Blood renders native controls into an offscreen texture, and each WebKit view occupies the visible part of its `v.surface` slot. Resizing the window updates the layout. Clipping hides the parts outside the slot without shrinking the page's viewport. The [GTK adapter](../pkg/dracula_web/gtk_shell.h) limits the backing texture to 8,192 pixels per axis and 16,777,216 pixels in total. Beyond those limits, the visible area starts at the upper left. The runner chooses 1× or 2× when opening the window. Moving it to another display does not change that backing scale.

Only trusted application pages receive JavaScript and the native message handler. Use `Html.parse` with `Preview` for AI replies. The [WebKit adapter](../pkg/dracula_web/web_linux.c) creates an ephemeral session for each view and replaces the view when its trust mode changes.

If the compiler cannot find the GTK or WebKitGTK headers, the [fallback](../pkg/dracula_web/web_stub.c) returns zero from `desktop_scale`. The runner opens Blood's native window and web slots report `.Unavailable`. The counter keeps its native controls and the reply shows a text summary. After installing the headers, rebuild the native code. A binary linked against WebKitGTK requires the corresponding runtime libraries on the target machine.

## Package and install

Run `dracula package` for the tarball or `dracula package --installer` for both outputs. The CLI creates adjacent SHA-256 files. By default the desktop ID is derived from the directory name. Set `DRACULA_BUNDLE_ID` to a stable ASCII reverse-DNS identifier before packaging if the title has no ASCII letters or digits, or if you need your own namespace.

Both formats support native and WebUI apps. For WebUI apps, build with the WebKitGTK headers and install the matching runtime on the destination. The Debian package records detected system dependencies. Signed updates are unavailable on Linux. The following example uses the Counter Desk project.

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

The [Blood CI runner](../tools/ci.blood) builds the CLI, runs the framework and WebUI checks, verifies the tarball and Debian metadata and exercises a relocated GTK host. Install Node.js 20 or newer for the TypeScript checks. Start in the framework checkout. On software rendering, disable DMA-BUF for WebKit and leave its process sandbox enabled.

```sh
sudo apt-get install xvfb xauth x11-xkb-utils python3-xlib libxtst6 fonts-noto-cjk dbus-daemon
GDK_BACKEND=x11 GSK_RENDERER=cairo WEBKIT_DISABLE_DMABUF_RENDERER=1 \
  xvfb-run -a -s "-screen 0 1600x1100x24" dbus-run-session -- \
  blood run tools/ci.blood
```

For a narrower check after building the CLI and fetching dependencies, run just the [package and SDK tests](../tools/package_smoke.blood).

```sh
GDK_BACKEND=x11 GSK_RENDERER=cairo xvfb-run -a dbus-run-session -- \
  blood run tools/package_smoke.blood -- "$PWD/dracula" --host --web
```

The `--web` flag packages the SQLite template and checks WebKitGTK and SQLite in the extracted executable and Debian dependencies. Omit it to package the minimal native app. The separate [window test](../tools/linux_window_test.py) starts its own private Xvfb, finds the new process's window and sends four clicks. It checks that the glyphs change and return to zero, then requests a normal close.

To check the WebKitGTK views from a checkout with dependencies fetched, run the [WebUI window test](../tools/linux_web_window_test.py). It starts its own Xvfb and D-Bus session. The `readelf` check confirms that the counter links WebKitGTK.

```sh
mkdir -p dist
blood build bridge.main --dev --frozen -o dist/bridge
blood build hybrid.main --dev --frozen -o dist/hybrid
readelf --wide --dynamic dist/bridge | grep 'NEEDED.*libwebkitgtk-6.0'
/usr/bin/python3 tools/linux_web_window_test.py --bridge dist/bridge
/usr/bin/python3 tools/linux_web_window_test.py --hybrid dist/hybrid
```

Earlier WebUI verification used Ubuntu 24.04 under WSL2 and Mesa software rendering. On Xvfb, the counter test clicked both layers, checked the rendered digits and repeated the clicks after resizing. The hybrid test switched between daily and weekly replies and checked the number and relative widths of the HTML bars. Both apps closed normally. The [bridge button test](bridge.md#check-the-integration) also ran on WSLg Wayland with `bridge.smoke.main`.

Hardware acceleration on physical Linux, IME candidate placement and system-wide Debian installation remain unverified. Linux tray support, signed updates, RPM and Arch packaging remain outside this implementation.
