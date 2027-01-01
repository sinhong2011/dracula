# 建立第一個應用程式

> 執行計數器，追蹤按鈕送出的訊息，再讓每次點擊從加一改為加二。

[安裝 CLI](https://sinhong2011.github.io/dracula/guide/zh-hant/installation) 後，請選擇一個尚未建立 `Counter` 資料夾的位置。`minimal` 範本已包含可執行的計數器和測試。

## 執行計數器

```sh
dracula new Counter --template minimal
cd Counter
dracula dev
```

按兩次 **Add one**，再將語言切換為繁體中文並變更外觀。數字應維持在 **2**，直到你按下「歸零」。

14 個範本都包含 `llms.txt` 和 `.agents/skills/dracula/SKILL.md`。計數器執行期間，可以在另一個終端機執行 `dracula docs --lang zh-Hant`，查閱繁體中文元件索引。

## 追蹤按鈕訊息

開啟 `app/main.blood`。以下程式碼都已包含在[範本](https://github.com/sinhong2011/dracula/blob/v0.6.0/examples/minimal/main.blood)中。`Model` 儲存數字和語言，`Msg` 列出應用程式能處理的操作。

```blood
@derive(Copy)
struct Model { count: u64 = 0, lang: dracula.Locale = .En }

@derive(Copy)
enum Msg { Add, Reset, Theme, Language(dracula.Locale) }
```

在 `draw` 裡，[按鈕](https://sinhong2011.github.io/dracula/guide/zh-hant/components/button)的識別鍵是 `"add"`。按鈕文字會隨語言改變，按下時都會送出 `Msg.Add`。

```blood
dracula.action(mut v, p, "add", dracula.tr(lang, "Add one", "加一", "加一"), .Primary, Msg.Add)
```

`update` 收到訊息後，只會修改對應的狀態。下次繪製畫面時，`draw` 會讀取 `app.state.count`，顯示最新的數字。

```blood
fn update(mut app: dracula.App<Model>, move msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg {
        .Add => app.state.count += 1
        .Reset => app.state.count = 0
        .Theme => app.dark = !app.dark
        .Language(next) => app.state.lang = next
    }
}
```

## 改成每次加二

在 `update` 裡，將 `.Add => app.state.count += 1` 改成 `.Add => app.state.count += 2`。再用下面這行取代 `draw` 裡的加一按鈕，讓三種語言的按鈕文字都符合新的行為。

```blood
dracula.action(mut v, p, "add", dracula.tr(lang, "Add two", "加二", "加二"), .Primary, Msg.Add)
```

存檔後，建置成功就會重新啟動應用程式，計數器從零開始。按兩次「加二」，確認數字變成 **4**。若編譯失敗，`dracula dev` 會保留上次成功執行的視窗，讓你繼續修正程式碼。

## 更新測試

在 `app/main_tests.blood` 裡，將 `app.state.count == 1` 改成 `app.state.count == 2`。測試在切換外觀和語言前只送出一次 `Add`，所以預期結果是 2。歸零後的預期值仍是 0。

按 Ctrl+C 停止 `dracula dev`，再從專案目錄執行測試。

```sh
dracula test
```

請將 `dracula.lock` 和 `package.lock` 納入版本控制，方便其他開發者用相同版本的相依套件建置。
