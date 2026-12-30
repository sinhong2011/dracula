# 接入现有项目

> 将 Dracula 源码加入工作区，保留原有的构建脚本和事件循环。

用 `adopt` 将框架源码和应用放在一起。如果希望由 Blood 下载框架，请改用 [Git 依赖](https://sinhong2011.github.io/dracula/guide/zh-hans/package)。

## 准备工作区

以下示例使用 PowerShell 7 和 Blood 0.0.26。将 `MyApp` 和 Dracula 源码目录放在同一级，确认 `MyApp` 根目录下有 `workspace.blood` 和 `package.blood`。

在 `workspace.blood` 中保留已有成员，加入 `pkg/dracula`。如果原来只有根包，配置如下。

```blood
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.26"
}
```

将以下条目合并到 `package.blood` 的 `deps` 中。已声明的包只需补齐权限，避免重复添加。

```blood
Dep { name: "dracula", allow_ffi: true }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## 复制与验证

在 **Dracula 根目录** 运行一次以下命令。

```powershell
./dracula.ps1 adopt ../MyApp
```

CLI 会将源码复制到 `pkg/dracula`，并把文件哈希值记录在 `dracula.lock` 中。如果其中任何一项已存在，命令就会停止。先按原有流程构建原生依赖，再切换到应用目录运行检查。

```powershell
Set-Location -LiteralPath ../MyApp
blood pkg lock
blood pkg fetch
blood check --frozen
blood test --engine native --frozen
```

执行原有的发布构建。检查并一起提交工作区配置、包清单、复制的源码、`package.lock` 和 `dracula.lock`。

## 更新本地副本

将 Dracula 切换到目标版本，再从 Dracula 根目录运行以下命令。

```powershell
./dracula.ps1 sync ../MyApp
```

如果 `sync` 检测到本地修改，请先比对差异再重试。更新后重新运行上述检查。[完整接入指南（繁体中文）](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.md)还介绍了系统托盘菜单、键盘焦点和自定义事件循环的集成方式。
