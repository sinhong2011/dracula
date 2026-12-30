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

For a cross-platform project, include `dracula.SystemFontHost` in the services provided by `main` and resolve the faces once before opening windows. Linux needs this step to find installed Chinese fonts through Fontconfig. The [minimal template](../examples/minimal/main.blood) already includes it.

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

Use `lang="zh-Hant"` or `lang="zh-Hans"` on the document or a subtree. The [shared stylesheet](live/blood/tokens.css) starts with the system UI family and supplies regional fallbacks. Code blocks keep their monospace stack. Windows Chromium reported Segoe UI, Microsoft YaHei UI, Microsoft JhengHei UI and Consolas respectively for English, Simplified Chinese, Traditional Chinese and code in the test fixture. Other machines can resolve different fonts.

The native tests cover component selection, weight slots, alignment and unchanged custom faces. The screenshots show the result on the tested machines. Fonts can vary with the language packs installed on an end user's system.
