# 添加 Git 依赖

> 在 Blood 桌面应用中锁定 Dracula 的 Git 版本，并用 package.lock 跟踪更新。

使用 Blood 0.0.30 直接从 Git 引用时，请指定 [72b3833](https://github.com/sinhong2011/dracula/commit/72b38338afcd1ce13d7ec2d7e9a317c7af54e70b) 或更新的版本。这个提交修复了 Windows 使用 Clang 21 时的链接错误和[启动事件包的权限问题](https://sinhong2011.github.io/dracula/guide/zh-hans/desktop-services)。使用 v0.7.0 CLI 套件的项目无需调整。升级时，请在 `workspace.blood` 中将 `toolchain` 设为 `"0.0.30"`，并参阅[迁移指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/blood-0.0.30.md)。

这种方式让 Blood 自动获取 Dracula。如果想将框架源码放在工作区，请改用 [CLI 接入现有项目](https://sinhong2011.github.io/dracula/guide/zh-hans/adoption)。同时使用两种方式会产生两个名为 `dracula` 的包。

## 检查原生权限

Blood 0.0.30 会检查应用调用原生代码和接收回调的权限。在 `package.blood` 的 `deps` 中合并以下条目，并保留已有权限。

```blood
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
```

## 添加 Dracula

在 `package.blood` 所在的目录运行以下命令。

```sh
blood pkg add github:sinhong2011/dracula@72b38338afcd1ce13d7ec2d7e9a317c7af54e70b --path=pkg/dracula --allow-ffi
blood check --frozen
```

检查并一起提交 `package.blood` 和 `package.lock`。锁文件能让其他开发者和 CI 使用相同版本。

## 升级

在 `package.blood` 中修改 Git 版本，然后更新锁文件并运行原生测试。

```sh
blood pkg update
blood pkg fetch
blood test --engine native --frozen
```

[完整依赖指南（英文）](https://github.com/sinhong2011/dracula/blob/main/docs/package.md)提供了包清单示例、计数器示例和 系统托盘包的安装方法。
