# Tooltip

> Hover over Storage, focus it with Tab or tap it to see how much space is in use. Press Escape to dismiss.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#tooltip) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/tooltip.blood#L46)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tooltip

```blood
pub fn tooltip<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, text: str, state: TooltipState,
    send: |TooltipState| -> Msg, trigger: |mut ui.View<Msg>| -> (),
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `text` | `str` | Short explanation of the control. An empty string disables the hint. |
| `state` | `TooltipState` | Hidden, Visible or Dismissed. After Escape, moving within the button keeps the hint closed. |
| `send` | `\|TooltipState\| -> Msg` | Convert a tooltip state change into an app message. |
| `trigger` | `\|mut ui.View<Msg>\| -> ()` | Draw one focusable button. Keep its action or send .Visible for a help button. |

## Usage

Start with dracula.TooltipState.Hidden. In update, assign the state from Msg.Tip(state) to app.state.tip. Reserve 40 points above the button for the hint.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.tooltip(mut v, p, "tip", "5 GB of 10 GB used", s.tip,
    { state => Msg.Tip(state) }) { mut v =>
    dracula.action(mut v, p, "storage", "Storage", .Plain, Msg.Tip(.Visible))
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
