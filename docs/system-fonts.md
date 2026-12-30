# System fonts and Chinese text

Dracula uses the host's installed fonts. A view can change language while the rest of the app stays in another language. The [embedded counter](embedding.md) below shows Simplified Chinese on the left and Traditional Chinese on the right at 150% Windows scaling.

![Two native Windows views showing 计数器 and 計數器](images/system-fonts-windows.png)

| Platform | Latin text and numbers | Simplified Chinese | Traditional Chinese |
| --- | --- | --- | --- |
| Windows | Blood's Segoe UI defaults | Microsoft YaHei UI | Microsoft JhengHei UI |
| macOS | Core Text system UI | Core Text fallback | Core Text fallback |
| Linux | System sans-serif | Fontconfig with zh-CN | Fontconfig with zh-TW |

Windows still uses DirectWrite for fallback. Linux checks installed families for Chinese character coverage and prefers a matching regional variant. No font files ship in the template, SDK or Debian package. Install a Chinese font on systems that lack one. On Ubuntu, `fonts-noto-cjk` is one option. The [Fontconfig test](../tools/linux_font_test.c) covers missing fonts, localized variants and bounded output.

The [same grid](../examples/gallery/grid_preview.blood) at 2× scale shows Traditional Chinese headings, English filenames and right-aligned numbers on [Windows](images/grid-fonts-windows.png) and [macOS on M1 Pro](images/grid-fonts-macos.png).

## New and existing apps

On Windows, `dracula.run`, `dracula.next` and `dracula.next_multi` register the two Chinese families automatically when `Window.fonts` is empty. Pass the active locale to `dracula.palette` when drawing. macOS uses Core Text automatically.

For a cross-platform project, include `dracula.SystemFontHost` in the services provided by `main` and resolve the faces once before opening windows. Linux needs this step to find installed Chinese fonts through Fontconfig. All CLI templates include it, including the native layer of the [bridge](../examples/bridge/main.blood) and [hybrid](../examples/hybrid/main.blood) examples. The [scaffolding test](../tools/scaffold_tests.ps1) checks each generated entry point.

```blood
pub fn main() -> u8 {
    provide { dracula.SystemFontHost, ui.WindowHost } {
        let window = dracula.Window { title: "Counter", fonts: dracula.system_fonts() }
        dracula.run(window, dracula.App.new(Model {}), draw, update)
    }
}

fn draw(app: dracula.App<Model>, mut v: ui.View<Msg>) {
    let lang = app.state.lang
    let p = dracula.palette(app.dark, lang)
    dracula.label(mut v, p, "counter", dracula.tr(lang, "Counter", "計數器", "计数器"), .Heading)
}
```

- The [multi-window example](../examples/multi_window/main.blood) passes the registrations once on its main window. A custom loop using `runner.next` directly can call `dracula.install_system_fonts(mut runner)` once after opening the runner, under the same services.
- For embedding, pass the registrations to `Surface.new` as shown in the [exports](../examples/embed/exports.blood). The surface reapplies them after a backing-scale change.
- For a custom control, resolve `let font = p.text_font(dracula.TextRole.Body.font(), text)` before measuring and use that same font for painting. Custom and monospaced faces keep their slots. Dracula reserves slots 240–247 for four weights per Chinese locale on Windows and Linux.
- Existing calls to `dracula.palette(dark)` still compile. Pass the locale to distinguish the two Chinese variants. A mixed run containing Chinese uses the selected family for that run. Entirely Latin runs keep their previous font.

## WebUI

Pass the same locale to the palette and the document constructor. The third argument on `Html.parse`, `AppPage.trusted`, `AppPage.development` and `AppPage.extensions` defaults to `.En`.

```blood
let lang = dracula.locale("zh-TW")
let p = dracula.palette(false, lang)
let preview = dracula.web.Html.parse("<p>已儲存</p>", false, lang)
let page = dracula.web.AppPage.trusted("<button>儲存</button>", false, lang)
```

Use `Html.parse` for generated replies. Only use `AppPage.trusted` for content you control. Each constructor sets the document's `lang` attribute. Replacing a trusted document will restart its scripts and cancel pending bridge jobs. In an interactive page you can instead set `document.documentElement.lang` from the active locale and update labels in place. For mixed content, set `lang="zh-Hant"` or `lang="zh-Hans"` on individual subtrees.

The [shared stylesheet](live/blood/tokens.css) starts with the system UI family and supplies regional fallbacks. Code blocks keep their monospace stack. The [Windows Chromium test](../tools/web_runtime_tests.mjs) inspects the actual glyphs when both Chinese font packs are installed. On the test machine, Chromium reported Segoe UI, Microsoft YaHei UI, Microsoft JhengHei UI and Consolas respectively for English, Simplified Chinese, Traditional Chinese and code in the test fixture. Other machines can resolve different fonts.

## Website and WASM previews

The landing page, QuartzDocs and the component gallery use the [same regional font lists](live/blood/fonts.css). Change the lists in [tokens.css](live/blood/tokens.css) and run `python tools/web_tokens.py` to update the site stylesheet and the offline Blood theme. Run the same command with `--check` to detect a stale copy.

The [canvas renderer](live/blood/render.js) reads the resolved font stack when the document language changes. It measures and draws centered text with that stack. The [Chrome regression test](../web/gallery/focus_test.py) switches a live grid between English, Traditional Chinese and Simplified Chinese, compares the font passed to canvas with the search field and heading, and checks button centering at six scale factors. Code and fixed-width labels retain their own font stacks.

Chrome reported the following installed fonts for the visible advanced grid title after switching the same page between languages. The canvas check compares the requested stack. Chrome reports actual glyph families for the HTML heading.

| Gallery title | Windows x64 | Mac M1 Pro |
| --- | --- | --- |
| Advanced data grid | Segoe UI | SF (.SF NS) |
| 進階資料表格 | Microsoft JhengHei UI | PingFang TC |
| 高级数据表格 | Microsoft YaHei UI | PingFang SC |

The native tests cover component selection, weight slots, alignment and unchanged custom faces. The screenshots show the result on the tested machines. Fonts can vary with the language packs installed on an end user's system.
