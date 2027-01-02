# 认识 Dracula

> 用 Blood 开发 Windows 和 macOS 原生桌面应用。

先在浏览器中试试[开关](https://sinhong2011.github.io/dracula/guide/zh-hans/components/switch)，再做一个桌面计数器。切换语言或主题时，计数器会保留当前的数字。

## 创建项目

1. [安装 CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation)，运行 `dracula doctor` 检查原生构建工具。
2. 用 `minimal` 模板[创建第一个应用](https://sinhong2011.github.io/dracula/guide/zh-hans/first-app)，看看点击按钮后，界面上的数字如何更新。
3. 浏览[组件库](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hans)。每个示例都有交互式预览、Blood 代码和参数说明。

已有 Blood 项目？请按照[接入指南](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)将 Dracula 添加到现有工作区。

## 窗口如何工作

`Model` 存储数据，`draw` 读取数据并绘制界面。用户操作组件时，组件会发送消息，由 `update` 更新数据。Dracula 负责管理窗口、输入和过渡动画。

[待办清单](https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/starter/main.blood)展示了这些部分如何配合。也可以试试[输入框](https://sinhong2011.github.io/dracula/guide/zh-hans/components/field)和[标签页](https://sinhong2011.github.io/dracula/guide/zh-hans/components/tabs)，看看其他组件如何沿用这套做法。

## 选择版本

[v0.7.0 发行版](https://github.com/sinhong2011/dracula/releases/tag/v0.7.0)收录 65 个组件示例。运行 `dracula gallery` 在桌面上试用，或运行 `dracula docs --full` 阅读完整离线文档。

Daybook 的 13 个示例包括[审批卡](https://sinhong2011.github.io/dracula/guide/zh-hans/components/approval-card)、[命令栏](https://sinhong2011.github.io/dracula/guide/zh-hans/components/command-bar)和[日历](https://sinhong2011.github.io/dracula/guide/zh-hans/components/calendar)。

Dracula v0.7.0 已收录 Daybook。搭配 Blood 0.0.30，运行 `dracula run --example daybook` 即可体验。[桌面服务指南](https://sinhong2011.github.io/dracula/guide/zh-hans/desktop-services)涵盖单实例、深链接、文件关联、系统凭据、权限管理、HTTP 和 WebSocket。

试试 [Daybook 的原生界面](https://sinhong2011.github.io/dracula/guide/zh-hans/daybook)，在同一份 Blood 日程表中混用 WinUI 3 控件或 macOS Liquid Glass。
