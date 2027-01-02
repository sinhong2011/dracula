# 桌面服务

> 在 Blood 应用中处理再次启动、保存凭据并取消后台连接。

在包含 `dracula.lock` 的项目根目录按需运行以下命令。Blood 0.0.30 会检查各包的 FFI 权限。[Dracula 兼容性测试](https://github.com/sinhong2011/dracula/actions/workflows/blood.yml)覆盖 Windows x64 和 Apple 芯片。

```sh
dracula add activation
dracula add system
dracula add net
dracula check
```

v0.7.0 请使用 `dracula add activation`。如果直接从 Git 引用 `dracula.activation`，请使用 [main 分支的修正版，并明确授予 `.Env` 权限](https://github.com/sinhong2011/dracula/blob/main/docs/activation.md#blood-manifests)。

## 用同一个窗口打开文件与链接

打开窗口前调用 `start`。再次启动会转交参数，返回 `.Forwarded` 后即可退出。只有主进程需要打开窗口、轮询事件，并在退出时调用 `close()`。读取命令行参数时，请在应用包声明 `.Env` 能力。

```blood
fn begin() -> dracula.activation.Status needs { std.sys.Env, dracula.activation.Host } {
    dracula.activation.start("org.example.notes")
}
```

请设置固定的应用标识符。Windows 安装程序会为当前用户注册「打开方式」选项和自定义网址协议。macOS 会将两者写入应用包。逐一验证收到的路径和网址，再交给应用处理。[启动事件与限制](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/activation.md)

```sh
dracula package --installer --scheme mynotes --file-ext mynote
```

## 系统凭据与权限

使用 Windows 凭据管理器或 macOS 钥匙串保存令牌。先用 `permission` 查询状态，等用户操作后才请求权限。请处理拒绝、等待中和不支持等结果。Mac 使用相机或麦克风时须在打包时提供用途说明。[系统服务 API](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/system.md)

```blood
fn camera() -> dracula.system.Access needs { dracula.system.Host } {
    dracula.system.permission(.Camera)
}
```

```sh
dracula package --camera-usage "Scan notes" --microphone-usage "Record voice notes"
```

## 后台 HTTP 和 WebSocket

启动一次连接，将任务保存在模型中，每帧只处理少量事件。用户停止操作或离开页面时调用 `cancel()`，完成后调用 `close()`。[网络服务指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/network.md)介绍请求头、超时、队列限制和二进制消息。

```blood
fn connect(url: str) -> Option<dracula.net.Job> needs { dracula.net.Host } {
    dracula.net.websocket(url)
}
```

Linux 支持转交启动参数。网络任务返回 `.None`，系统服务返回不可用或不支持，打包时不会注册文件关联和网址协议。
