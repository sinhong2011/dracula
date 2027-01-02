# Segmented control

> Switch between day, week and month.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#segmented) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/adjust.blood#L128)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.segmented

```blood
pub fn segmented<Msg>(mut v: ui.View<Msg>, key: str, labels: [str], values: [i32],
    selected: i32, spec: SegmentSpec, pick: |i32| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | Visible options in display order. |
| `values` | `[i32]` | One integer per label in the same order. |
| `selected` | `i32` | Value to highlight. An unknown value leaves all options clear. |
| `spec` | `SegmentSpec` | Cell width, colors and font. |
| `pick` | `\|i32\| -> Msg` | Maps the chosen value to a message. |

## Usage

Give each label a unique integer. Keep those values stable when translating the labels.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.segmented(mut v, "range", ["Day", "Week", "Month"], [0i32, 1i32, 2i32],
    s.range, dracula.SegmentSpec { cell: 78.0, track: p.canvas, text: p.ink,
        thumb: p.accent, selected: p.on_accent }) { value => Msg.Range(value) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
