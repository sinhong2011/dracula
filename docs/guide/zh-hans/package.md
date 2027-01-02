# 添加 Git 依赖

> 在 Blood 桌面应用中指定 Dracula v0.7.0，并用 package.lock 跟踪版本。

以下命令使用 Blood 0.0.30 和 Dracula v0.7.0。升级时，请在 `workspace.blood` 中将 `toolchain` 设为 `"0.0.30"`，并参阅[迁移指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/blood-0.0.30.md)。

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
blood pkg add github:sinhong2011/dracula@v0.7.0 --path=pkg/dracula --allow-ffi
blood check --frozen
```

检查并一起提交 `package.blood` 和 `package.lock`。锁文件能让其他开发者和 CI 使用相同版本。

## 升级

在 `package.blood` 中修改 Git 标签，然后更新锁文件并运行原生测试。

```sh
blood pkg update
blood pkg fetch
blood test --engine native --frozen
```

[完整依赖指南（英文）](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/package.md)提供了包清单示例、计数器示例和 系统托盘包的安装方法。
