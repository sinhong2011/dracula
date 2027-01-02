# Daybook 的原生界面

> 在 Blood 日程表中混用 WinUI 3 控件或 macOS Liquid Glass，测试菜单盖住原生按钮时如何处理点击和焦点。

在月历上选一天，把专注时间设为 **45 分钟**，再勾选一项任务。关闭侧边栏的原生界面选项，日期、时长和勾选状态都会保留。[Daybook](https://github.com/sinhong2011/dracula/tree/main/examples/daybook) 的原生控件和 Blood 组件共用同一份数据。

**请使用 `main` 分支。** [v0.6.0 安装包](https://sinhong2011.github.io/dracula/guide/zh-hans/installation)尚未包含 Daybook 和这些原生集成功能。可以先在浏览器试用 [Blood 月历](https://sinhong2011.github.io/dracula/guide/zh-hans/components/calendar)，再打开桌面应用操作系统原生控件。

## 从源码启动

安装 Git 和 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30)，将两者加入 PATH。macOS 可用 `xcode-select --install` 安装 Xcode Command Line Tools。Windows 需要 Visual Studio C++ x64 生成工具、Windows SDK 和含 Clang 与 `lld-link` 的 LLVM。

```sh
git clone --branch main https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

如果已有源码，在仓库根目录运行最后一行即可。Windows 默认使用 Blood 组件，支持原生界面的 Mac 默认启用两个选项。Daybook 使用本地示例数据，退出程序后会重置。

## Windows 11 x64 与 WinUI 3

WinUI 负责侧边栏导航、月历、时长和主题按钮，以及日程中的约会。Blood 负责周历、任务列表和筛选菜单。

[![Windows 上的繁体中文 Daybook。全部项目菜单展开在 WinUI 侧边栏上方，月历选中了 10 月 14 日。](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png)](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png)

实机截图 · Windows 11 · [浅色](https://sinhong2011.github.io/dracula/images/daybook-winui.png) · [深色](https://sinhong2011.github.io/dracula/images/daybook-winui-dark.png)

### 构建适配器

1. 安装 **Windows App Runtime 1.8 x64** 和含 C++/WinRT 的 Windows SDK。解压 `Microsoft.Web.WebView2` 版本 `1.0.3650.58` 的 NuGet 包，获取元数据文件。
2. 在 **x64 Native Tools Command Prompt** 中切换到仓库根目录。按照[路径设置说明](https://github.com/sinhong2011/dracula/blob/main/sdk/winui/BUILD.md#generate-headers-and-build)，将 `RUNTIME` 设为 x64 运行时目录，`WEBVIEW` 设为包内 `lib\Microsoft.Web.WebView2.Core.winmd` 文件的完整路径。
3. 将适配器和 Daybook 构建到同一个目录。

```text
set "OUT=%TEMP%\dracula-winui-x64"
blood run tools/build_winui.blood -- --out "%OUT%" ^
  --runtime "%RUNTIME%" --webview "%WEBVIEW%"
blood build daybook.main --release --frozen -o "%OUT%\Daybook.exe"
"%OUT%\Daybook.exe"
```

如果侧边栏中没有 **WinUI 3** 选项，请检查可执行文件旁是否有 `dracula_winui.dll` 和 `Dracula.Typography.xaml`。用同一版源码构建应用和适配器，确保两端都使用 **ABI 2**。文件缺失、版本不兼容或系统不支持时，依然可以使用 Blood 组件。

按 **F6** 进入第一个原生控件，**Shift+F6** 进入最后一个，**Tab** 移动焦点。在原生控件内按 **F6** 可以回到 Blood。

### 从点击追踪到状态更新

[专注时长选项](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/pages.blood)为每个原生按钮预留位置。以 45 分钟为例，布局中使用编号 23。

```blood
dracula.winui_slot(mut v, "minutes-45", 23, .Fill, .Fixed(36.0))
```

[Windows 端代码](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/windows.blood)用相同的编号，根据当前模型 `s` 创建按钮数据。

```blood
let item = dracula.WinUIItem {
    slot: 23, kind: .Button
    text: dracula.tr(s.lang, "45 min", "45 分鐘", "45 分钟")
    state: if s.minutes == 45 { 1 } else { 0 }
}
```

布局完成后，将这些控件的数据传给 `windows.sync`。点击按钮时，`windows.pop()` 会收到 `slot = 23`、`value = 1` 的事件。Daybook 将其转换为 `Msg.Duration(45)`，交给与 Blood 按钮共用的更新函数。详见[四种控件的事件对照表](https://github.com/sinhong2011/dracula/blob/main/docs/native-winui.md#control-and-event-reference)。

## macOS 与 Liquid Glass

在 Mac 上运行 `blood run daybook.main` 即可使用内置的 AppKit 适配器。侧边栏的两个选项可以单独切换。

- **玻璃材质**在侧边栏、月历、按钮和日程卡片下方添加原生材质。文字和输入仍由 Blood 处理。
- **原生工具栏**使用 AppKit 按钮处理搜索、语言和外观切换。关闭两个选项即可使用全 Blood 界面。

[![M1 Pro 上的深色 Daybook。日程摘要覆盖了部分玻璃侧边栏，右上角是原生工具栏。](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png)](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png)

实机截图 · Mac M1 Pro · [浅色](https://sinhong2011.github.io/dracula/images/daybook-mac.png) · [深色](https://sinhong2011.github.io/dracula/images/daybook-mac-dark.png)

macOS 26 及以上版本使用 Liquid Glass，旧版使用 Vibrancy。打开系统的**降低透明度**后，应用会改用不透明底色。需要显示原生材质的区域，画布和上层容器都应保持透明。

每帧先同步玻璃材质，再同步工具栏，最后读取按钮事件。下面的片段演示 [Daybook 的窗口循环](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood)，假设两个选项都已打开。

```blood
let host = runner.window_handle(ui.app.MAIN)
let p = a.theme().palette(a.state.lang)
let bar = native_bar(a)
a.state.layers = panels.sync(mut runner, ui.app.MAIN, p) != .Unavailable
a.state.glass = bar.sync_window(mut runner, ui.app.MAIN) != .Unavailable
if a.state.glass && bar.pop(host) is .Some(id) && !covered(a.state) {
    let msg = match id {
        1 => Msg.Page(.Search)
        2 => Msg.Language
        _ => Msg.Cycle
    }
    let _ = runner.send(mut a, ui.app.MAIN, move msg, update)
}
```

窗口宽度不足时，请保留 Blood 工具栏作为备用方案。如果直接管理场景，可用 [GlassBar.sync_scene](https://github.com/sinhong2011/dracula/blob/main/docs/native-glass.md#blood-overlays-and-the-appkit-toolbar)。

## 验证浮层行为

保持原生控件开启，在「日程」页操作三种 [Blood 浮层](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/overlays.blood)。

| 打开 | 操作和结果 | 实机截图 |
| --- | --- | --- |
| **全部项目** | 点击菜单外的月历日期。菜单关闭，原先选中的日期保持不变。 | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-menu.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-menu.png) |
| **日程摘要**（时钟） | 点击语言按钮。摘要关闭，语言不变。 | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-popover.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-popover.png) |
| **重置日程**（循环箭头） | 点击对话框外侧，对话框保持打开。按 **Escape** 取消，焦点回到原按钮。 | [WinUI](https://sinhong2011.github.io/dracula/images/daybook-winui-dialog.png) · [Mac](https://sinhong2011.github.io/dracula/images/daybook-mac-dialog.png) |

浮层打开时仍需每帧同步。背景遮罩的范围由所在的 stack 决定。要覆盖整个窗口，让 stack 贴齐窗口边缘，内边距设在内容区。局部浮层只拦截交互范围内的点击，完全被遮住的原生控件会让出焦点。纯文字提示不会拦截点击。
