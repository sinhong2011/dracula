# 檢查介面變更

> 檢查一般與減少動態效果兩種模式下的退場動畫，再用離線報告比對修改前後的畫面。

請在 Windows 或 macOS 上使用 PowerShell 7，從可信任的 [main 分支](https://github.com/sinhong2011/dracula/tree/main)專案根目錄執行以下指令。v0.5.0 的 CLI 尚未提供介面檢查功能。首次使用時，請依照[環境設定步驟](https://github.com/sinhong2011/dracula/blob/main/docs/ui-review.md#try-it-in-this-checkout)安裝 Python 3.10 以上版本、Pillow、Playwright 和 Chromium。

## 檢查退場動畫

這[兩個測試情境](https://github.com/sinhong2011/dracula/blob/main/.ui-review/config.json)都會在圖表載入期間停止[串流回覆](https://sinhong2011.github.io/dracula/guide/zh-hant/genui)。

```powershell
./dracula.ps1 ui-review motion --screen 'sse-stop,sse-stop-reduced'
```

依照指令輸出的路徑開啟 `index.html`。在 `sse-stop` 中，回覆應該一邊縮小一邊淡出，退場期間按鈕無法操作。開啟「減少動態效果」的 `sse-stop-reduced` 則應立即移除回覆。即使最後的截圖相同，也要檢查兩次的動畫曲線。

## 比對修改前後的畫面

先擷取使用者關閉比較卡片後的對話畫面。請保持這個 PowerShell 視窗開啟，稍後會用到這次執行的識別碼。

```powershell
$before = ./dracula.ps1 ui-review capture --screen mixed-return --json | ConvertFrom-Json
```

修改介面，重新建置受影響的網頁資源。使用同一部電腦、相同的瀏覽器和字型，再擷取一次畫面。

```powershell
$after = ./dracula.ps1 ui-review capture --screen mixed-return --json | ConvertFrom-Json
./dracula.ps1 ui-review compare --run-id $after.id --baseline $before.id
```

開啟第二次的報告，查看標示出來的像素差異。這次比對會保留已核准的基準圖。分享前請確認截圖沒有私人資料。[完整指南](https://github.com/sinhong2011/dracula/blob/main/docs/ui-review.md)也介紹了原生視窗、系統匣選單和多步驟操作的測試方式。
