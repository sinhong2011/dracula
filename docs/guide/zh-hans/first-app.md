# 创建第一个应用

> 运行计数器，跟踪按钮发出的消息，再让每次点击从加一改为加二。

[安装 CLI](https://sinhong2011.github.io/dracula/guide/zh-hans/installation) 后，请选择一个还没有 `Counter` 文件夹的位置。`minimal` 模板已包含可运行的计数器和测试。

## 运行计数器

```sh
dracula new Counter --template minimal
cd Counter
dracula dev
```

点击两次 **Add one**，再将语言切换为简体中文并更换主题。数字应保持在 **2**，直到你点击「归零」。

14 个模板都包含 `llms.txt` 和 `.agents/skills/dracula/SKILL.md`。计数器运行时，可以在另一个终端运行 `dracula docs --lang zh-Hans`，查阅简体中文组件索引。

## 跟踪按钮消息

打开 `app/main.blood`。以下代码都已包含在[模板](https://github.com/sinhong2011/dracula/blob/v0.7.0/examples/minimal/main.blood)中。`Model` 存储数字和语言，`Msg` 列出应用可以处理的操作。

```blood
@derive(Copy)
struct Model { count: u64 = 0, lang: dracula.Locale = .En }

@derive(Copy)
enum Msg { Add, Reset, Theme, Language(dracula.Locale) }
```

在 `draw` 中，[按钮](https://sinhong2011.github.io/dracula/guide/zh-hans/components/button)的标识键是 `"add"`。按钮文字会随语言改变，点击时都会发送 `Msg.Add`。

```blood
dracula.action(mut v, p, "add", dracula.tr(lang, "Add one", "加一", "加一"), .Primary, Msg.Add)
```

`update` 收到消息后，只会修改对应的状态。下次绘制界面时，`draw` 会读取 `app.state.count`，显示最新的数字。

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

在 `update` 中，将 `.Add => app.state.count += 1` 改成 `.Add => app.state.count += 2`。再用下面这行替换 `draw` 中的加一按钮，让三种语言的按钮文字都符合新的行为。

```blood
dracula.action(mut v, p, "add", dracula.tr(lang, "Add two", "加二", "加二"), .Primary, Msg.Add)
```

保存后，构建成功就会重启应用，计数器从零开始。点击两次「加二」，确认数字变为 **4**。如果编译失败，`dracula dev` 会保留上次成功运行的窗口，方便你继续修复代码。

## 更新测试

在 `app/main_tests.blood` 中，将 `app.state.count == 1` 改成 `app.state.count == 2`。测试在切换主题和语言前只发送一次 `Add`，所以预期结果是 2。归零后的预期值仍为 0。

按 Ctrl+C 停止 `dracula dev`，再从项目目录运行测试。

```sh
dracula test
```

请将 `dracula.lock` 和 `package.lock` 纳入版本控制，方便其他开发者使用相同版本的依赖项构建。
