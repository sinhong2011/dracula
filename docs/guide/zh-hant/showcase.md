# 應用案例

> 看看兩款桌面應用程式如何把 Dracula 接進既有的原生程式。

想先在本機試用小型範例，可以[開啟支援 WinUI 3 或 macOS Liquid Glass 的 Daybook](https://sinhong2011.github.io/dracula/guide/zh-hant/daybook)。

## MimoTrip

**Windows · macOS · Linux**

[![MimoTrip 0.3.6 使用 Loopback Lab 示範設定，顯示上下載流量圖和近期請求](https://sinhong2011.github.io/dracula/images/mimotrip.png)](https://sinhong2011.github.io/dracula/images/mimotrip.png)

MimoTrip 在同一個儀表板顯示即時流量、近期請求和連線狀態。Dracula 負責更新視窗、繪製流量圖和處理清單分頁，Rust 引擎負責分流。

[閱讀接入紀錄](https://github.com/sinhong2011/mimotrip/blob/main/lab/dracula.md) · [前往 MimoTrip 的 GitHub 專案](https://github.com/sinhong2011/mimotrip) · [試用迷你折線圖](https://sinhong2011.github.io/dracula/guide/zh-hant/components/sparkline)

## AshlarDisplay

**Windows 11 · x64 與 ARM64**

[![AshlarDisplay 並排顯示橫向與直向螢幕，並提供亮度、音量與 HDR 控制項](https://sinhong2011.github.io/dracula/images/ashlardisplay.png)](https://sinhong2011.github.io/dracula/images/ashlardisplay.png)

AshlarDisplay 可以排列螢幕、調整亮度和音量。從 v0.7.5 起，Dracula 負責滑桿、開關、轉場，以及視窗和系統匣的三語翻譯。Windows 常駐程式負責管理裝置和外掛，關閉視窗後仍可從系統匣操作。

[下載 v0.7.5](https://github.com/sinhong2011/ashlardisplay/releases/tag/v0.7.5) · [閱讀接入紀錄](https://github.com/sinhong2011/ashlardisplay/blob/v0.7.5/docs/DRACULA.md)

[前往 AshlarDisplay 的 GitHub 專案](https://github.com/sinhong2011/ashlardisplay) · [試用滑桿](https://sinhong2011.github.io/dracula/guide/zh-hant/components/slider) · [試用開關](https://sinhong2011.github.io/dracula/guide/zh-hant/components/switch)
