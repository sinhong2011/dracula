# 桌面服務

> 在 Blood 應用處理第二次啟動、儲存憑證與取消背景連線。

在有 `dracula.lock` 的專案根目錄按需執行以下指令。Blood 0.0.30 會檢查套件的 FFI 權限。[Dracula 相容性測試](https://github.com/sinhong2011/dracula/actions/workflows/blood.yml)涵蓋 Windows x64 和 Apple 晶片。

```sh
dracula add activation
dracula add system
dracula add net
dracula check
```

v0.7.0 請使用 `dracula add activation`。如果直接從 Git 引用 `dracula.activation`，請使用 [main 分支的修正版，並明確授予 `.Env` 權限](https://github.com/sinhong2011/dracula/blob/main/docs/activation.md#blood-manifests)。

## 用同一個視窗開啟檔案與連結

開啟視窗前呼叫 `start`。第二次啟動會轉交參數，回傳 `.Forwarded` 後即可結束。只有主程序需要開啟視窗、輪詢事件，並在結束時呼叫 `close()`。讀取命令列參數時，請在 app 套件宣告 `.Env` 能力。

```blood
fn begin() -> dracula.activation.Status needs { std.sys.Env, dracula.activation.Host } {
    dracula.activation.start("org.example.notes")
}
```

請設定固定的應用程式識別碼。Windows 安裝程式會為目前使用者註冊「開啟檔案」選項及自訂網址協定。macOS 會將兩者寫入應用程式套件。逐一驗證收到的路徑和網址，再交給應用程式處理。[啟動事件與限制](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/activation.md)

```sh
dracula package --installer --scheme mynotes --file-ext mynote
```

## 系統憑證與權限

使用 Windows 認證管理員或 macOS 鑰匙圈儲存權杖。先用 `permission` 查詢狀態，等使用者操作後才請求權限。要處理拒絕、等待中和不支援等結果。Mac 使用相機或麥克風時須在封裝時提供用途說明。[系統服務 API](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/system.md)

```blood
fn camera() -> dracula.system.Access needs { dracula.system.Host } {
    dracula.system.permission(.Camera)
}
```

```sh
dracula package --camera-usage "Scan notes" --microphone-usage "Record voice notes"
```

## 背景 HTTP 和 WebSocket

建立一次連線，將工作保存在模型中，每幀只處理少量事件。使用者停止操作或離開畫面時呼叫 `cancel()`，完成後呼叫 `close()`。[網路服務指南](https://github.com/sinhong2011/dracula/blob/v0.7.0/docs/network.md)說明標頭、逾時、佇列限制和二進位訊息。

```blood
fn connect(url: str) -> Option<dracula.net.Job> needs { dracula.net.Host } {
    dracula.net.websocket(url)
}
```

Linux 支援轉交啟動參數。網路工作會回傳 `.None`，系統服務會回報無法使用或不支援，封裝時不會註冊檔案關聯與網址協定。
