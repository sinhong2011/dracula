<h1 align="center">Dracula</h1>

<p align="center">用 <a href="https://github.com/anomalyco/blood">Blood</a> 开发 Windows、macOS 和 Linux 原生桌面应用。</p>
<p align="center"><a href="README.md">English</a> · <a href="README.zh-Hant.md">繁體中文</a> · <strong>简体中文</strong></p>

<p align="center">
  <a href="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml?query=branch%3Amain"><strong>Blood 0.0.30 兼容性验证</strong></a> ·
  <a href="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml?query=branch%3Amain"><img src="https://github.com/sinhong2011/dracula/actions/workflows/blood.yml/badge.svg?branch=main&amp;event=push" alt="Blood 0.0.30 在 Windows x64 和 macOS arm64 上的检查和原生测试"></a>
  <a href="https://github.com/sinhong2011/dracula/actions/workflows/linux.yml?query=branch%3Amain"><img src="https://github.com/sinhong2011/dracula/actions/workflows/linux.yml/badge.svg?branch=main&amp;event=push" alt="Blood 0.0.30 on Linux x64"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/starter-zh-Hans-dark.png">
    <img src="docs/images/starter-zh-Hans-light.png" width="780" alt="Dracula 示例应用的待办清单、主题切换按钮和三种界面语言选项">
  </picture>
</p>

Dracula 负责窗口管理、输入处理、转场动画和剪贴板操作反馈。你可以用 `Model` 保存应用状态，用 Blood 的 `ui.View` 绘制界面，在 `update` 中处理消息。[待办清单示例](examples/starter/main.blood) 展示了这些部分如何配合工作。

[文档网站](https://sinhong2011.github.io/dracula/guide/zh-hans/) · [应用案例](https://sinhong2011.github.io/dracula/guide/zh-hans/showcase/) · [在线演示](https://sinhong2011.github.io/dracula/live/) · [下载版本](https://github.com/sinhong2011/dracula/releases/tag/v0.7.0) · [直接安装 Blood 包](docs/package.md) · [CLI 命令](CLI-HELP.txt)

**[试用 65 个 WebAssembly 示例](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans)**，支持简体中文、繁体中文和英文。可以用键盘[排序数据表格](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#data-grid)、[设置提醒时间](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#time-picker)或[切换选项卡](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans#tabs)。每个示例都附有可复制的 Blood 代码、API 参数说明和源码链接。

使用 AI 编程助手时，可以分享[简体中文文档索引](https://sinhong2011.github.io/dracula/llms.zh-Hans.txt)或[英文完整指南](https://sinhong2011.github.io/dracula/llms-full.txt)。在组件页点击“复制给 AI”可获取当前语言的说明和代码，也能直接读取[简体中文 Markdown 示例](https://sinhong2011.github.io/dracula/reference/zh-Hans/search-field.md)。[三语 JSON 目录](https://sinhong2011.github.io/dracula/gallery/catalog.json)提供函数签名、版本信息和各语言的文档地址。

也可以下载 [Windows x64](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/gallery-0.1.0-windows-x64.zip) 或 [macOS arm64](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/gallery-0.1.0-macos-arm64.zip) 原生版组件库，无需安装编译器即可试用。

[试用对话中的生成式界面](https://sinhong2011.github.io/dracula/replies/?lang=zh-Hans) · 可在同一条回复中嵌入 HTML 图表，并用 OpenUI Lang 或 ChatKit JSON 生成原生控件。参阅[接入指南](docs/genui.md)和[桌面示例](examples/hybrid)。

## 在 Blood UI 中混用原生控件

[Daybook](examples/daybook/main.blood) 用同一份 Blood 模型管理日历、任务清单和浮层。打开「全部项目」菜单，再点击日历上的其他日期。菜单会关闭，原先选中的日期保持不变。

| Windows 11 · WinUI 3 | macOS · M1 Pro 上的 Liquid Glass |
| --- | --- |
| [![Blood 筛选菜单展开在 WinUI 侧边栏与日历上方](docs/images/daybook-winui-menu.png)](docs/images/daybook-winui-menu.png) | [![Blood 日程摘要覆盖玻璃侧边栏，AppKit 工具栏变暗](docs/images/daybook-mac-popover.png)](docs/images/daybook-mac-popover.png) |

Dracula v0.7.0 已收录 Daybook。搭配 Blood 0.0.30，运行 `dracula run --example daybook` 即可体验。[桌面服务指南](https://sinhong2011.github.io/dracula/guide/zh-hans/desktop-services/)涵盖单实例、深链接、文件关联、系统凭据、权限管理、HTTP 和 WebSocket。

```sh
dracula add activation
dracula add system
dracula add net
```

- **Windows 11 x64** · 安装 Windows App Runtime 1.8，并[一起构建适配器与应用](sdk/winui/BUILD.md)。勾选 **WinUI 3** 即可使用原生导航栏、日历、按钮和日程列表。未安装适配器时会沿用 Blood 组件。
- **macOS** · 可分别切换 [AppKit 工具栏与玻璃材质](docs/native-glass.md)。macOS 26 使用 Liquid Glass，旧版使用 Vibrancy。

[跟着 Daybook 实践](https://sinhong2011.github.io/dracula/guide/zh-hans/daybook/) · [WinUI 事件](docs/native-winui.md) · [主题](docs/themes.md) · [五种文字样式](docs/typography.md) · [日程规划](docs/planner.md) · [对话与审批](docs/conversation.md)

## 安装 CLI

[Dracula v0.7.0](https://github.com/sinhong2011/dracula/releases/tag/v0.7.0) 提供 Windows x64 和 Apple 芯片 Mac 的原生 CLI。Linux x64 可从源码构建。开发应用前，请将 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) 和 Git 加入 PATH。无需安装 PowerShell 或 Go。

| 平台 | 原生构建工具 |
| --- | --- |
| Windows x64 | Visual Studio C++ x64 Build Tools、Windows SDK、LLVM Clang 和 `lld-link` |
| macOS (Apple silicon) | Xcode Command Line Tools |
| [Linux x64](docs/linux.md) | Clang 19+、wgpu-native 29、Vulkan 和桌面开发库 |

请在新的空文件夹下载，并为 `--prefix` 指定尚不存在的目录。以下命令会在当前终端优先使用 v0.7.0。要永久生效，请将安装后的 `bin` 目录加到用户 PATH 或 shell 配置文件的搜索路径前端。

### Windows x64 · 命令提示符

```bat
set "BASE=https://github.com/sinhong2011/dracula/releases/download/v0.7.0"
set "KIT=dracula-0.7.0-windows-x64.zip"
curl.exe -fLO "%BASE%/%KIT%"
curl.exe -fLO "%BASE%/%KIT%.sha256"
certutil -hashfile "%KIT%" SHA256
type "%KIT%.sha256"
```

如果 `curl.exe` 下载失败，可以用浏览器将 [Windows 压缩包](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip)和[校验文件](https://github.com/sinhong2011/dracula/releases/download/v0.7.0/dracula-0.7.0-windows-x64.zip.sha256)保存到同一个文件夹。在该文件夹中运行上面的 `set "KIT=dracula-0.7.0-windows-x64.zip"`、`certutil` 和 `type` 三行命令。

请对照 `certutil` 输出的 64 位 SHA-256 哈希值和校验文件的第一列。**确认完全相符后再执行下一步。**

```bat
tar.exe -xf "%KIT%" && dracula\bin\dracula.exe install --prefix "%LOCALAPPDATA%\DraculaCLI\0.7.0"
set "PATH=%LOCALAPPDATA%\DraculaCLI\0.7.0\bin;%PATH%"
dracula --version
```

### macOS · Apple 芯片

以下命令会先验证校验值，再解压。安装成功后会显示 `Dracula 0.7.0`。

```sh
base=https://github.com/sinhong2011/dracula/releases/download/v0.7.0
kit=dracula-0.7.0-macos-arm64.tar.gz
curl -fLO "$base/$kit" &&
curl -fLO "$base/$kit.sha256" &&
shasum -a 256 -c "$kit.sha256" &&
tar -xzf "$kit" &&
./dracula/bin/dracula install --prefix "$HOME/.local/opt/dracula/0.7.0" &&
export PATH="$HOME/.local/opt/dracula/0.7.0/bin:$PATH" &&
dracula --version
```

### Linux x64 · 从源码构建

请先按照 [Linux 指南](docs/linux.md)准备开发环境。其他平台可参阅[源码构建指南](docs/blood-0.0.30.md)。

```sh
git clone --branch v0.7.0 --depth 1 https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
../dracula install --prefix "$HOME/.local/opt/dracula/0.7.0"
export PATH="$HOME/.local/opt/dracula/0.7.0/bin:$PATH"
cd ../..
```

## 从 v0.6.0 升级

按照上方步骤将 v0.7.0 安装到新目录，保留旧版。用 `dracula --version` 和 `dracula doctor` 确认当前使用的 CLI 和编译器，等应用测试通过后再移除旧版。

若项目有 `dracula.lock`，请先提交或备份修改，并在 `workspace.blood` 设置 `toolchain: "0.0.30"`。接着在项目根目录执行以下命令。`dracula update` 只同步项目的框架包，CLI 本身会保持已安装的版本。

```sh
dracula update
blood pkg update
blood pkg fetch
dracula skills install
dracula check
dracula test
```

提交前请检查 `dracula.lock` 与 `package.lock` 的变更。若曾直接修改框架包，请先合并这些修改再同步。通过 Git 引入包的项目请参阅[包管理指南](docs/package.md)。

## 创建第一个应用

```sh
dracula doctor
dracula new MyNotes --template minimal
cd MyNotes
dracula dev
```

请选择尚不存在的目录。修改 `app/main.blood` 并保存，构建成功后应用会自动重启，失败时保留上次的窗口。已有缓存时可加 `--offline` 跳过下载。

每个新项目都包含 [Dracula Skill](.agents/skills/dracula/SKILL.md) 和 `llms.txt`。在现有 Blood 项目中运行 `dracula skills install` 可补齐缺少的文件，并保留本地修改。用 `dracula docs --skill` 查看指引，或用 `dracula docs --lang zh-Hans` 阅读简中索引。

用 `--template` 选择[模板](https://sinhong2011.github.io/dracula/#templates)，默认为 `starter`。加上 `--run` 即可在创建后直接运行。

[minimal](examples/minimal/main.blood) · [starter](examples/starter/main.blood) · [sidebar](examples/sidebar/main.blood) · [dashboard](examples/dashboard/main.blood) · [multi-window](examples/multi_window/main.blood) · [tray](examples/traydemo/main.blood)

运行 `dracula new Replies --template hybrid --run`，即可在同一条回复中显示[禁用脚本的 HTML 图表和原生控件](docs/genui.md#run-the-example)。点击 **Compare with last week**，即可从每日统计切换到两周对比。Linux 用户请先[安装 WebKitGTK](docs/linux.md#run-webui-in-a-gtk-window)。

用 `--template bridge` 创建[原生窗口与交互式 WebView](docs/bridge.md)。[计数器示例](examples/bridge/main.blood)演示内置网页调用 Blood，以及原生按钮将状态传回网页。点击 **Auto +5** 再点击 **Stop**，即可试用[可取消的流式传输](docs/bridge.md#stream-records-and-cancel-work)。AI 回复继续使用禁用脚本的预览。

要用 [TypeScript 开发界面](docs/typescript.md)，请先安装 Node.js 20+，再运行 `dracula new Desk --template typescript --run`。[入口模块](examples/bridge/typescript/web/main.ts)会加载 CSS，并通过生成的类型绑定调用 Blood。使用 `dracula dev` 时，修改导入的文件就能实时更新页面。

用 `--template services` 创建[文件监控示例](docs/services.md)。原生窗口和网页同步显示文件变更次数，只有原生程序能指定路径和操作系统托盘。

用 `dracula new Notes --template sqlite --run` 创建[本地笔记](docs/sqlite.md)。在原生输入框保存笔记，从 WebView 归档，重启应用后再恢复。

用 `--template extensions` 创建[内置字数统计工具的编辑器](docs/extensions.md)。可以移除工具、修改草稿，再加载已签名的版本，整个过程都不必重启。

用 `--template embed` [将两个 Blood 视图放入现有窗口](docs/embedding.md)。Win32、AppKit 或 GTK 4 宿主可以调整视图大小、分别切换主题，并在原生工具栏显示两边的合计。

[系统字体指南](docs/system-fonts.md)介绍如何为每个视图独立切换英文、简中和繁中。Windows 简中优先使用微软雅黑 UI，繁中优先使用微软正黑体 UI。

用 `--template updates` 创建[原生更新窗口](docs/update-client.md)，显示已签名的更新说明，让用户跳过版本或设置稍后提醒。可在[本地测试升级与启动失败后的自动回滚](docs/updates.md#try-it-without-publishing)。

请将 `dracula.lock` 和 `package.lock` 纳入版本控制。已有 Blood 项目请参考[接入指南](docs/adoption.md)。

<details>
<summary>从源码运行待办清单示例</summary>

请在 [v0.7.0 源码](https://github.com/sinhong2011/dracula/tree/v0.7.0)根目录运行以下命令。

```sh
dracula doctor
dracula fetch
dracula run
```

示例默认使用繁体中文。在侧边栏选择**简体**，输入一条待办事项，再切换语言。界面文字会随之更新，输入框里的草稿会保留。关闭应用后，待办事项不会保存。

</details>

## 浏览组件并打包

![Dracula Gallery](docs/images/gallery.png)

| 命令 | 功能 |
| --- | --- |
| `dracula gallery` | 打开[组件库](examples/gallery)，试用组件并复制示例。 |
| `dracula add i18n` | 在 `app/translations.blood` 创建翻译函数和测试。 |
| `dracula add web` | 在受管理的项目中添加 `dracula.web` 包。 |
| `dracula add watch` | 添加[文件监控服务](docs/services.md)，跟踪原生程序指定的本地文件。 |
| `dracula add sqlite` | 添加 [SQLite](docs/sqlite.md) 查询和事务支持，纯原生程序也能使用。 |
| `dracula extensions pack` | 为受信任的 WebView [签署运行时扩展包](docs/extensions.md#sign-your-own-tool)。 |
| `dracula embed [--release]` | 为 Windows x64、Apple 芯片 Mac 或 Linux x64 构建[动态库和 C SDK](docs/embedding.md)。 |
| `dracula bindings [--check]` | 从 Blood 数据结构和公开方法、事件列表生成 [Blood 分派代码和 TypeScript 客户端](docs/bridge.md#share-types-between-blood-and-typescript)，或检查两端是否同步。 |
| `dracula assets [--check]` | 将 [HTML、CSS、脚本和图片](docs/bridge.md#bundle-web-files)嵌入程序供离线使用。在 bridge 模板中使用 `dracula dev` 可热更新页面并保留原生状态。 |
| `dracula add tray` | 安装 Windows 托盘与 macOS 菜单栏包，按[示例](examples/traydemo/main.blood)接入事件循环。 |
| `dracula update` | 从已安装的 CLI 同步框架包。升级 CLI 请重新运行新版安装程序。 |
| `dracula package` | 在 `dist/` 生成 ZIP 或 Linux tar.gz 和 SHA-256 校验值。 |
| `dracula package --installer` | 同时生成 [Windows 当前用户安装程序或 macOS 磁盘映像](docs/signing.md#build-an-installer)，Linux 可生成 [Debian 安装包](docs/linux.md#package-and-install)。 |
| `dracula package --updates` | 打包应用更新工具，生成[已签名的版本清单](docs/updates.md)。 |
| `dracula package --sign` | 使用自己的证书[签署应用程序和安装包](docs/signing.md)。macOS 加上 `--notarize` 会上传给 Apple 公证。 |

打包内容包括可执行文件和 Dracula 许可证。Windows 版未签名，macOS 的 `.app` 使用临时签名。额外资源、正式签名和公证由发布者处理。

## 用 Blood 创建窗口

在这个计数器示例中，点击按钮会发送 `Msg.Add` 消息。消息处理函数将计数加一，下次绘制时，窗口就会显示新的数值。

```blood
namespace app

@derive(Copy) enum Msg { Add }
@derive(Copy) struct Model { count: u64 = 0 }

fn draw(app: dracula.App<Model>, mut v: ui.View<Msg>) {
    let p = dracula.palette(app.dark)
    let bg = v.style(ui.Style { bg: .Some(p.canvas) })
    v.col("root", ui.Box { h: .Fill, gap: 12.0, pad: ui.Insets.all(24.0), style: bg }) { mut v =>
        dracula.label(mut v, p, "count", "Count ${app.state.count}", .Title)
        dracula.action(mut v, p, "add", "Add one", .Primary, Msg.Add)
    }
}

fn update(mut app: dracula.App<Model>, move msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg { .Add => app.state.count += 1 }
}

pub fn main() -> u8 {
    provide { ui.WindowHost } {
        dracula.run(dracula.Window { title: "Counter", width: 640.0, height: 420.0 },
            dracula.App.new(Model {}), draw, update)
    }
}
```

要试运行计数器，请用上面的代码替换新项目中的 `app/main.blood`，并相应修改 `app/main_tests.blood` 中针对待办清单的测试。

## 应用案例

[MimoTrip](https://sinhong2011.github.io/dracula/guide/zh-hans/showcase/#mimotrip) 在 Windows、macOS 和 Linux 上用 Dracula 绘制流量图、处理请求列表分页，Rust 引擎负责分流。

[AshlarDisplay](https://sinhong2011.github.io/dracula/guide/zh-hans/showcase/#ashlardisplay) 使用 Dracula 的亮度和音量滑块、过渡动画以及窗口与系统托盘共用的三语翻译。Windows 常驻进程负责控制硬件。[下载 v0.7.5](https://github.com/sinhong2011/ashlardisplay/releases/tag/v0.7.5)。

## 按需求查找示例

| 需求 | 参考代码 |
| --- | --- |
| 支持文本输入、快捷键和主题切换的窗口 | [待办清单](examples/starter/main.blood) · [交互测试](examples/starter/main_tests.blood) |
| 主窗口与浮动面板 | [多窗口示例](pkg/dracula/windows_tests.blood) |
| 控制事件顺序或接入原生宿主的事件循环 | [Pump](pkg/dracula/pump.blood) · [事件测试](pkg/dracula/pump_tests.blood) |
| 转场动画、滑块或图表 | [动效](pkg/dracula/motion.blood) · [控件](pkg/dracula/adjust.blood) · [图表](pkg/dracula/charts.blood) |
| 英文、繁体中文和简体中文界面 | [语言选择和文本格式化](pkg/dracula/i18n.blood) · [翻译测试](pkg/dracula/i18n_tests.blood) |
| Windows 托盘与 macOS 菜单栏的多语言菜单 | [托盘示例](examples/traydemo/main.blood) · 在仓库根目录运行 `dracula run --tray` |

## 构建应用与查看缓存

以下命令可在 Dracula 仓库或生成的项目根目录中运行。

| 命令 | 作用 |
| --- | --- |
| `dracula build --release` | 将优化后的可执行文件写入 `dist/`。 |
| `dracula build --watch --profile` | 保存文件后自动重新构建，显示编译耗时和缓存命中情况。需手动重启应用才能运行新版本。 |
| `dracula cache stats` | 分别显示当前工作区缓存和共享缓存的占用情况。 |
| `dracula cache clean --dry-run` | 估算清理当前工作区缓存可释放的空间。 |
| `dracula ui-review capture` | [截取桌面窗口、系统菜单、离屏画面与 WebUI，并检查动效](docs/ui-review.md)（英文指南）。 |
| `dracula ui-review interact` | 在 Windows 和 macOS [验证托盘应用能隐藏、还原窗口并正常退出](docs/ui-review.md#verify-tray-interactions)。 |
| `dracula ui-review journey` | [运行原生与 WebUI 场景测试](docs/ui-review.md#run-a-journey)，预加载测试数据、重启后检查状态并逐步截图。 |
| `dracula ui-review journey --config icons` | [检查 45 个不依赖字体的图标](docs/ui-review.md#check-for-blank-or-repeated-icons)，找出深浅色主题下的空白或重复图案。 |

要更新框架包，请在 Dracula 仓库根目录运行 `dracula sync ../MyNotes`。同步前会检查本地修改，应用代码、构建脚本和 Blood 锁文件都会保留。

<details>
<summary>验证框架或生成预览图</summary>

```sh
dracula check
dracula lint
dracula test
dracula preview
blood run tools/ci.blood -- --release
```

在 Dracula 仓库根目录运行以上命令。`preview` 会离屏渲染待办清单示例，将预览图保存到 `dist/starter.png`。最后一行会在本机测试打包、安装临时 CLI 并验证更新，不会发布版本。

</details>

---

[接入指南（繁体中文）](docs/adoption.md) · [开发指南（繁体中文）](docs/guide.zh-Hant.md) · [核心包](pkg/dracula) · [托盘与菜单栏插件](pkg/dracula_tray)

Dracula 的桌面 API 和命令行工具设计参考了 [MyGo](https://github.com/egoist/mygo) 和 [Native Shell](https://github.com/longbridge/nsh)。
详见[功能对照与测试范围](docs/framework-comparison.md)。

## 许可证

Dracula 采用 [MIT 许可证](LICENSE)。命令行工具会在每个 Dracula 包中附上许可证文件，并保留应用自身的许可证文件。
