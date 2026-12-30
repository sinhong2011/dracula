# 检查界面变更

> 检查常规模式和减少动态效果模式下的退场动画，再用离线报告对比修改前后的画面。

请在 Windows 或 macOS 上使用 PowerShell 7，从可信的 [main 分支](https://github.com/sinhong2011/dracula/tree/main)项目根目录运行以下命令。v0.5.0 的 CLI 尚未提供界面检查功能。首次使用时，请按照[环境配置步骤](https://github.com/sinhong2011/dracula/blob/main/docs/ui-review.md#try-it-in-this-checkout)安装 Python 3.10 或更高版本、Pillow、Playwright 和 Chromium。

## 检查退场动画

这[两个测试场景](https://github.com/sinhong2011/dracula/blob/main/.ui-review/config.json)都会在图表加载期间停止[流式回复](https://sinhong2011.github.io/dracula/guide/zh-hans/genui)。

```powershell
./dracula.ps1 ui-review motion --screen 'sse-stop,sse-stop-reduced'
```

根据命令输出的路径打开 `index.html`。在 `sse-stop` 中，回复应该一边收起一边淡出，退场期间按钮无法操作。开启“减少动态效果”的 `sse-stop-reduced` 则应立即移除回复。即使最后的截图相同，也要检查两次的动画曲线。

## 对比修改前后的画面

先截取用户关闭比较卡片后的对话画面。请保持这个 PowerShell 窗口开启，稍后会用到这次运行的 ID。

```powershell
$before = ./dracula.ps1 ui-review capture --screen mixed-return --json | ConvertFrom-Json
```

修改界面，重新构建受影响的网页资源。使用同一台电脑、相同的浏览器和字体，再截取一次画面。

```powershell
$after = ./dracula.ps1 ui-review capture --screen mixed-return --json | ConvertFrom-Json
./dracula.ps1 ui-review compare --run-id $after.id --baseline $before.id
```

打开第二次的报告，查看标出的像素差异。这次对比会保留已批准的基准图。分享前请确认截图没有私人数据。[完整指南](https://github.com/sinhong2011/dracula/blob/main/docs/ui-review.md)还介绍了原生窗口、系统托盘菜单和多步操作的测试方法。
