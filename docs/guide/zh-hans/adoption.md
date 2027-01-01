# 接入现有项目

> 将 Dracula 源码加入工作区，保留原有的构建脚本和事件循环。

使用[原生 v0.6.0 CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 和 Blood 0.0.30，将 Dracula 源码复制到工作区。如果希望让 Blood 通过 `package.lock` 管理版本，请参阅 [Git 依赖指南](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## 准备工作区

在应用根目录打开终端，确认该目录下有 `workspace.blood` 和 `package.blood`。以下命令中的 `.` 代表当前目录。

在 `workspace.blood` 中保留已有成员，加入 `pkg/dracula`。如果原来只有根包，配置如下。

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.30"
}
```

将以下条目合并到 `package.blood` 的 `deps` 中。已声明的包只需补齐权限，避免重复添加。

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## 复制与验证

在应用根目录运行一次 `adopt`。

```sh
dracula adopt .
```

CLI 会将源码复制到 `pkg/dracula`，并把文件哈希值记录在 `dracula.lock` 中。如果其中任何一项已存在，命令就会停止。按原有流程构建原生依赖，再在同一目录运行检查。

```sh
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

执行原有的发布构建。检查并一起提交工作区配置、包清单、复制的源码、`package.lock` 和 `dracula.lock`。

## 添加 AI 编程助手指南

如需 `.agents/skills/dracula/SKILL.md` 和 `llms.txt`，可运行以下命令。已有同名文件时会保留原内容。运行 `dracula docs --full` 可查看完整离线参考。

```sh
dracula skills install
```

## 更新本地副本

安装目标版本的 CLI，再在应用根目录运行以下命令。`sync` 会使用该版 CLI 随附的源码。

```sh
dracula sync .
```

如果 `sync` 检测到本地修改，请先比对差异再重试。更新后重新运行上述检查。[完整接入指南（繁体中文）](https://github.com/sinhong2011/dracula/blob/v0.6.0/docs/adoption.md)还介绍了系统托盘菜单、键盘焦点和自定义事件循环的集成方式。
