# Slider

> Drag the thumb or use the arrow keys to adjust the percentage.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#slider) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L44)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.percent_slider

```blood
pub fn percent_slider<Msg>(mut v: ui.View<Msg>, key: str, label: str, value: i32,
    live: bool, spec: PercentSpec, change: |PercentChange| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `key` | `str` | Stable ID within the parent. |
| `label` | `str` | Accessible name for the slider. |
| `value` | `i32` | Integer percentage clamped to 0–100. |
| `live` | `bool` | True during a drag. Clear on release or cancel. |
| `spec` | `PercentSpec` | Width, colors, optional ticks and wheel input. |
| `change` | `\|PercentChange\| -> Msg` | Converts .Set, .Drag or .Wheel into a message. |

## Usage

Store both fields from .Drag. Pass live back on the next draw so the thumb follows the pointer without easing.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.percent_slider(mut v, "level", "Slider", s.level, s.live,
    dracula.PercentSpec { width: 220.0, track: p.line, fill: p.accent }) { change =>
    Msg.Slide(change)
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
