# Embed Blood views in a desktop app

Let the existing app keep its window, toolbar and event loop. Give each Dracula view its own scene, model, theme, locale and event queue. The [counter](../examples/embed/main.blood) uses the same draw and update functions in standalone and hosted mode.

The source branch includes a C SDK for Windows x64, macOS arm64 and [Linux x64](linux.md). Put the [Blood 0.0.30 CLI](blood-0.0.30.md) and Clang on PATH. Build on the target machine. These commands create a sibling project.

```sh
dracula new ../HostedCounter --template embed
cd ../HostedCounter
dracula embed --release
```

Use `dracula dev` to work on the component in a standalone window. Omit `--release` for a development library. To run the command from the original directory, use `dracula embed --project ../HostedCounter --release`.

## Run the Windows host

Use the x64 Native Tools Command Prompt for Visual Studio with LLVM and the Windows SDK on the path. From the generated project, run the following.

```cmd
cd dist\embed\windows-x64
clang -std=c11 -O2 -Wall -Wextra -Werror -I. dracula_host.c dracula_win.c examples/windows.c -o counter.exe -luser32 -lgdi32 -limm32 -lshell32
counter.exe "%CD%\dracula_view.dll"
```

![Win32 toolbar and two independently styled Blood counters](images/embed-windows.png)

Click **+1** on the left. The toolbar total increases and the other counter stays put. Resize the window, switch themes, then remove the right view and bring it back. Tab moves within a scene. Ctrl+Tab moves to a sibling control in the [Win32 example](../sdk/embed/examples/windows.c).

## Run the Mac host

With Xcode Command Line Tools installed, run the following in a shell from the generated project.

```sh
cd dist/embed/macos-arm64
clang -std=c11 -O2 -Wall -Wextra -Werror -I. -fobjc-arc dracula_host.c dracula_mac.m examples/macos.m -framework AppKit -framework CoreGraphics -o counter
./counter "$PWD/libdracula_view.dylib"
```

![AppKit toolbar and two Blood counters on a MacBook Pro with M1 Pro](images/embed-macos.png)

The [AppKit example](../sdk/embed/examples/macos.m) uses Auto Layout for the toolbar and two container views. Each embedded view tracks its container. **Swap themes** sends separate requests. **Reset counters** updates both models without synthesizing user clicks.

## Run the Linux host

From the generated project, use the [Linux build environment](linux.md). The GTK 4 adapter is a child widget. The SDK places the matching wgpu-native library next to the Blood library and configures a relative loader path.

```sh
cd dist/embed/linux-x64
cc -std=c11 -O2 -Wall -Wextra -Werror -I. dracula_host.c dracula_gtk.c examples/linux.c -o counter $(pkg-config --cflags --libs gtk4) -ldl -lm -pthread
./counter "$PWD/libdracula_view.so"
```

The [GTK example](../sdk/embed/examples/linux.c) launches in English and Traditional Chinese. This capture uses `zh-Hans` on the left to compare the two [system font](system-fonts.md) variants. Each view keeps its own language when the toolbar swaps the themes.

![Two GTK 4 views with Simplified and Traditional Chinese titles](images/embed-linux.png)

## Integrate the SDK

Copy the SDK to your project. Keep the library and adapter from the same build. Include [dracula.h](../sdk/embed/dracula.h) and compile `dracula_host.c` plus the adapter for your platform. Keep `dracula_internal.h` alongside them. The generated `dracula_abi.h` describes the low-level Blood exports. The CLI checks their signatures at build time and the host checks the ABI version at load time.

Use one module for the library and attach as many views as needed. Run all calls on the owning UI thread, which must be the main thread on macOS. The parent argument is an HWND, an NSView pointer or a GtkBox pointer. In Objective-C with ARC use `(__bridge void *)container`.

```c
#include "dracula.h"

typedef struct {
    DraculaModule *module;
    DraculaView *view;
} Panel;

int mount_panel(Panel *panel, const char *library, void *parent) {
    panel->module = dracula_open(library);
    if (!panel->module) return 0;
    panel->view = dracula_attach(panel->module, parent,
        "{\"count\":2,\"dark\":false,\"locale\":\"en\"}");
    if (!panel->view) {
        dracula_close(panel->module);
        panel->module = NULL;
        return 0;
    }
    return 1;
}

void unmount_panel(Panel *panel) {
    dracula_detach(panel->view);
    dracula_close(panel->module);
    *panel = (Panel){0};
}
```

- **Layout.** On Windows, call `MoveWindow` or `SetWindowPos` on the HWND from `dracula_native(view)` during initial layout and resize. It starts at zero size. On macOS, the NSView fills its parent automatically. On Linux the returned GtkWidget expands in the parent GtkBox.
- **Lifetime.** The native handle is borrowed. Always call `dracula_detach` once per successful attach, even if the parent removed the child first. A retired view returns NULL from `dracula_native`. After detach the pointer is invalid. `dracula_close` returns zero if views remain.
- **Windows unloading.** During testing, unloading the renderer before process teardown caused a crash. The host [pins the loaded DLL](https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulehandleexw) until exit. Closing views frees their state and buffers. Exit the host before rebuilding or replacing the DLL.
- **SDK rebuilds.** The CLI records managed files in `.dracula-embed.sha256` and refuses to overwrite local edits. Keep host changes in a separate source tree. Additional files such as the compiled counter may stay in the output folder.

## Exchange messages

The counter accepts `{}` for defaults or the complete launch record shown above. The host sets the initial state and sends requests. Only user changes emit events. The toolbar drains both queues and reads the latest totals when something changes.

```c
char out[DRACULA_BUFFER];
int n = dracula_call(view, "{\"op\":\"set\",\"count\":17}", out, sizeof out);
if (n > 0) handle_snapshot(out);
while ((n = dracula_take(view, out, sizeof out)) > 0) handle_event(out);
```

Replace `handle_snapshot` and `handle_event` with the host's JSON handlers. Call `dracula_take` periodically on the UI thread. The return value is the UTF-8 byte count excluding the trailing NUL, zero for an empty queue or −1 on error. Use the full 4097-byte output buffer. Each message can contain up to 4096 UTF-8 bytes. A short read leaves the event queued.

| Example request | Result |
| --- | --- |
| `{"op":"get"}` | Read state without repainting an idle scene |
| `{"op":"set","count":17}` | Set an integer from 0 to 999999 |
| `{"op":"theme","dark":true}` | Switch this view's theme |
| `{"op":"locale","locale":"zh-Hans"}` | Change the language for this view. The demo provides en, zh-Hant and zh-Hans |

Replies include `count`, `dark` and the last laid-out center of **+1** as `x` and `y` in logical points for the smoke test. Before layout both coordinates are zero. An increment from two emits `{"event":"changed","count":3}`. Each view holds 64 messages. `Events.emit` returns false on overflow. The example drops the new notification and refreshes from the latest state. Applications requiring delivery must handle a full queue explicitly.

To replace the counter, edit `app/main.blood`. Define your launch data, model, messages, request parser and drawing functions. Invalidate the scene after a host mutation. Keep the ABI names and signatures in [exports.blood](../examples/embed/exports.blood) and adapt its state and theme access to your model. [Surface](../pkg/dracula/embed.blood) manages the offscreen window, clock, scene and backing scale.

## Limits and verification

Use a trusted absolute UTF-8 library path, including a drive letter on Windows. Loading a native library executes code with the host's permissions. Keep the file and its directory under application control. The SDK does not authenticate the publisher. It adds no capabilities to [generated HTML previews](genui.md). Never select a library or forward native requests based on generated content.

The adapters forward pointer, keyboard, scroll, composition and text events. They schedule frames during animation and reuse BGRA pixels at rest. Rendering includes a pixel readback and a copy. The SDK supports 0.75× to 3.2× backing scales, caps each side at 8192 pixels and caps a surface at 16,777,216 pixels. A native per-control accessibility tree, full system IME testing, and production distribution signatures remain open.

Append `--test` to any counter command to run the host assertions and exit. From a source checkout with dependencies fetched, run the [package smoke test](../tools/package_smoke.blood) on an interactive desktop. It relocates the SDK and exercises a separate C host process. The `--host` flag adds the platform window test.

```sh
blood run tools/package_smoke.blood -- "$PWD/dracula" --host --skip-installer
```

In the Windows developer prompt, pass `"%CD%\dracula.exe"` as the CLI path. Install fonts with Simplified and Traditional Chinese coverage for the title comparison. The core test switches the title to Simplified Chinese, restores Traditional Chinese and checks the original pixels after changing scale. See the [verification matrix](framework-comparison.md#desktop-embedding-verification) for the tested scenarios.
