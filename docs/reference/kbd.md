# Dracula · Keycaps · 鍵帽 · 键帽 · `main only`

Switch between Windows and macOS shortcut labels.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#kbd) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/showcase.blood#L42)

Use the [source package](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.en.md) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.kbd

```blood
pub fn kbd<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, keys: [str])
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme colors from dracula.palette(app.dark).
- `key` (`str`) Stable ID within the parent.
- `keys` (`[str]`) Key names in reading order, one per keycap.

## Usage

Pass one label per key. Register the shortcut separately in your app.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.kbd(mut v, p, "shortcut", ["Ctrl", "Shift", "P"])
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
