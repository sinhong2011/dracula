# 認識 Dracula

> 用 Blood 開發 Windows 和 macOS 原生桌面應用程式。

先在瀏覽器試試[開關](https://sinhong2011.github.io/dracula/guide/zh-hant/components/switch)，再做一個桌面計數器。切換語言或外觀時，計數器會保留目前的數字。

## 建立專案

1. [安裝 CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation)，執行 `dracula doctor` 檢查原生建置工具。
2. 用 `minimal` 範本[建立第一個應用程式](https://sinhong2011.github.io/dracula/guide/zh-hant/first-app)，看看按下按鈕後，畫面上的數字如何更新。
3. 瀏覽[元件庫](https://sinhong2011.github.io/dracula/gallery/?lang=zh-Hant)。每個範例都有互動預覽、Blood 程式碼和參數說明。

已有 Blood 專案？請依照[接入指南](https://sinhong2011.github.io/dracula/guide/zh-hant/adoption)將 Dracula 加入現有工作區。

## 視窗如何運作

`Model` 儲存資料，`draw` 讀取資料並繪製畫面。使用者操作元件時，元件會送出訊息，由 `update` 更新資料。Dracula 負責管理視窗、輸入和轉場。

[待辦清單](https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/starter/main.blood)展示了這些部分如何配合。也可以試試[輸入欄位](https://sinhong2011.github.io/dracula/guide/zh-hant/components/field)和[分頁](https://sinhong2011.github.io/dracula/guide/zh-hant/components/tabs)，看看其他元件如何沿用這套做法。

## 選擇版本

[v0.7.0 發行版](https://github.com/sinhong2011/dracula/releases/tag/v0.7.0)收錄 65 個元件範例。執行 `dracula gallery` 在桌面上試用，或執行 `dracula docs --full` 閱讀完整離線文件。

Daybook 的 13 個範例包括[核准卡](https://sinhong2011.github.io/dracula/guide/zh-hant/components/approval-card)、[指令列](https://sinhong2011.github.io/dracula/guide/zh-hant/components/command-bar)和[月曆](https://sinhong2011.github.io/dracula/guide/zh-hant/components/calendar)。

Dracula v0.7.0 已收錄 Daybook。搭配 Blood 0.0.30，執行 `dracula run --example daybook` 即可體驗。[桌面服務指南](https://sinhong2011.github.io/dracula/guide/zh-hant/desktop-services)涵蓋單一實例、深連結、檔案關聯、系統憑證、權限管理、HTTP 和 WebSocket。

試試 [Daybook 的原生介面](https://sinhong2011.github.io/dracula/guide/zh-hant/daybook)，在同一份 Blood 行程表中混用 WinUI 3 控制項或 macOS Liquid Glass。
