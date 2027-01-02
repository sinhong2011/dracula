# Typography

Run `blood run daybook.main` from the source checkout to see the current scale. The same five roles apply to Blood panels, Glass surfaces, WebUI and opt-in WinUI 3 text styles. Dimensions are logical units before display scaling.

| Role | Size | Line height | Weight | Example |
| --- | ---: | ---: | ---: | --- |
| Title | 26 | 32 | 600 | Page title or selected date |
| Heading | 17 | 24 | 600 | Card and section headings |
| Body | 14 | 21 | 400 | Messages, paragraphs and editing |
| Label | 13 | 18 | 500 | Buttons, time labels and grid cells |
| Caption | 12 | 16 | 400 | Timestamps, hints and secondary details |

## Blood

```blood
dracula.text(mut v, p, "title", "Daybook", .Heading)
dracula.text(mut v, p, "description", "Upcoming tasks", .Body, .Secondary)
dracula.text(mut v, p, "time", "10:45", .Caption, .Tertiary)
```

Use `text` for wrapping content with an independent tone. Existing `label` and `paragraph` calls keep their secondary Caption color. The legacy `.Muted` role is Body with secondary ink. The four emphasis levels are Primary (100%), Secondary (72%), Tertiary (55%) and Disabled (38%). Blood uses the palette's contrast-adjusted `muted` color for Secondary, including on glass. Reserve Disabled for unavailable actions. Decorative fills, animation progress and focus rings have their own opacity.

For custom widgets, start with `dracula.TextRole.Label.font()`. Use `.weighted(.Semibold)` for emphasis, `.mono()` for code and `.scaled(factor)` for content zoom. Apply `p.text_font(font, value)` before measuring and drawing the same text. Keep the system font stack for Chinese and English. Pass `dracula.system_fonts()` to `Window.fonts` as in the gallery.

[Liquid Glass](native-glass.md) can change the backing without changing text metrics. The AppKit bar caption reads Label from Blood. System buttons and SF Symbols retain their platform styling.

## WebUI

The WebUI theme exposes `--type-title`, `--type-heading`, `--type-body`, `--type-label` and `--type-caption` as CSS font shorthands. Append `-size`, `-line-height` or `-weight` to use a single metric. `--type-code` uses the same scale with a monospace family. The documentation theme imports the prefixed `--dr-type-*` variables.

```css
.task { font: var(--type-body); color: var(--ink-primary) }
.time { font: var(--type-caption); color: var(--ink-secondary) }
```

## WinUI 3

Daybook's optional [WinUI 3 islands](native-winui.md) load [Dracula.Typography.xaml](../sdk/winui/Dracula.Typography.xaml) from beside the adapter DLL. The [build helper](../sdk/winui/BUILD.md) copies the dictionary there. Native navigation, button labels and agenda rows use the shared text styles. CalendarView retains its Windows template. With the adapter off, Blood draws the same model.

For a separate WinUI 3 application with its own XAML resources, include the dictionary as a XAML Page. Add the following entry to `Application.Resources` in the existing `ResourceDictionary.MergedDictionaries` after `XamlControlsResources`.

```xml
<ResourceDictionary Source="ms-appx:///Dracula.Typography.xaml"/>
```

The keyed styles leave the application's default templates, font fallback and theme brushes intact.

```xml
<StackPanel Spacing="8">
    <TextBlock Text="Daybook" Style="{StaticResource DraculaTitleTextStyle}"/>
    <TextBlock Text="Upcoming tasks" Style="{StaticResource DraculaBodyTextStyle}"
               Opacity="{StaticResource DraculaSecondaryOpacity}"/>
    <Button>
        <TextBlock Text="Save" Style="{StaticResource DraculaLabelTextStyle}"/>
    </Button>
</StackPanel>
```

All five styles follow `Dracula<Role>TextStyle`. Set `Dracula<Tone>Opacity` on a text element when needed. Avoid applying opacity to the entire card or multiplying it by an existing disabled treatment.

## Validate changes

The [native scale](../pkg/dracula/typography.blood) defines the metrics. When changing them, align [tokens.css](live/blood/tokens.css), run `python tools/web_tokens.py` and `python tools/typography.py`, then rebuild the [WASM previews](../web/README.md).

- A CLI built from this checkout runs the native typography check with `dracula lint`. It reports the source file and line for direct font constructors, raw weights, literal line spacing and text alpha in framework components and gallery code. Consumer projects retain the standard Blood lint rules.
- `python tools/web_tokens.py --check` checks the generated CSS, embedded theme and framework-owned WebUI styles. It does not inspect user HTML.
- `python tools/typography.py --check` checks cross-platform metrics and the WinUI dictionary.
