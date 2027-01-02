# 应用案例

> 看看两款桌面应用如何将 Dracula 接入现有的原生程序。

想先在本地试用小型示例，可以[打开支持 WinUI 3 或 macOS Liquid Glass 的 Daybook](https://sinhong2011.github.io/dracula/guide/zh-hans/daybook)。

## MimoTrip

**Windows · macOS · Linux**

[![MimoTrip 0.3.6 使用 Loopback Lab 演示配置，显示上传和下载流量图与近期请求](https://sinhong2011.github.io/dracula/images/mimotrip.png)](https://sinhong2011.github.io/dracula/images/mimotrip.png)

MimoTrip 在同一个仪表板上显示实时流量、近期请求和连接状态。Dracula 负责更新窗口、绘制流量图和处理列表分页，Rust 引擎负责分流。

[阅读接入记录](https://github.com/sinhong2011/mimotrip/blob/main/lab/dracula.md) · [访问 MimoTrip 的 GitHub 项目](https://github.com/sinhong2011/mimotrip) · [试用迷你折线图](https://sinhong2011.github.io/dracula/guide/zh-hans/components/sparkline)

## AshlarDisplay

**Windows 11 · x64 和 ARM64**

[![AshlarDisplay 并排显示横向与纵向显示器，并提供亮度、音量和 HDR 控件](https://sinhong2011.github.io/dracula/images/ashlardisplay.png)](https://sinhong2011.github.io/dracula/images/ashlardisplay.png)

AshlarDisplay 可以排列显示器、调整亮度和音量。从 v0.7.5 起，Dracula 负责滑块、开关、过渡动画，以及窗口和系统托盘的三语翻译。Windows 常驻进程负责管理设备和插件，关闭窗口后仍可从系统托盘操作。

[下载 v0.7.5](https://github.com/sinhong2011/ashlardisplay/releases/tag/v0.7.5) · [阅读接入记录](https://github.com/sinhong2011/ashlardisplay/blob/v0.7.5/docs/DRACULA.md)

[访问 AshlarDisplay 的 GitHub 项目](https://github.com/sinhong2011/ashlardisplay) · [试用滑块](https://sinhong2011.github.io/dracula/guide/zh-hans/components/slider) · [试用开关](https://sinhong2011.github.io/dracula/guide/zh-hans/components/switch)
