# 应用案例

> 看看两款桌面应用如何将 Dracula 接入现有的原生程序。

## MimoTrip

**Windows · macOS · Linux**

[![MimoTrip 0.3.6 使用 Loopback Lab 演示配置，显示上传和下载流量图与近期请求](https://sinhong2011.github.io/dracula/images/mimotrip.png)](https://sinhong2011.github.io/dracula/images/mimotrip.png)

MimoTrip 在同一个仪表板上显示实时流量、近期请求和连接状态。Dracula 负责更新窗口、绘制流量图和处理列表分页，Rust 引擎负责分流。

[阅读接入记录](https://github.com/sinhong2011/mimotrip/blob/main/lab/dracula.md) · [访问 MimoTrip 的 GitHub 项目](https://github.com/sinhong2011/mimotrip) · [试用迷你折线图](https://sinhong2011.github.io/dracula/guide/zh-hans/components/sparkline)

## AshlarDisplay

**Windows · 开发版**

[![AshlarDisplay 并排显示横向与纵向显示器，并提供亮度、音量和 HDR 控件](https://sinhong2011.github.io/dracula/images/ashlardisplay.png)](https://sinhong2011.github.io/dracula/images/ashlardisplay.png)

AshlarDisplay 可以排列显示器、调整亮度和音量。开发版已接入 Dracula 的滑块、开关、过渡动画和三语界面，Windows 常驻进程继续管理设备、插件和系统托盘。

画面来自 Windows 版。公开发布的 v0.7.4 尚未包含 Dracula 集成。

[访问 AshlarDisplay 的 GitHub 项目](https://github.com/sinhong2011/ashlardisplay) · [试用滑块](https://sinhong2011.github.io/dracula/guide/zh-hans/components/slider) · [试用开关](https://sinhong2011.github.io/dracula/guide/zh-hans/components/switch)
