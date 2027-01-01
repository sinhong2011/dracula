# Dracula · Spinner · 載入指示器 · 加载指示器 · `main only`

Pause and resume a simulated sync. With reduced motion, the indicator stays still and the text shows what’s happening.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#spinner) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/loading.blood#L29)

Use the [source package](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.en.md) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.spinner

```blood
pub fn spinner<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, label: str)
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme colors from dracula.palette(app.dark).
- `key` (`str`) Stable ID within the parent.
- `label` (`str`) Visible description of the task. Use an empty string if nearby text already describes it.

## Usage

Use a short label describing the task. Toggle s.paused in update to remove the spinner while the task is paused.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
if s.paused {
    dracula.label(mut v, p, "paused", "Sync paused", .Muted)
} else {
    dracula.spinner(mut v, p, "sync", "Syncing files")
}
dracula.action(mut v, p, "toggle", if s.paused { "Resume" } else { "Pause" },
    .Plain, Msg.ToggleSync)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
