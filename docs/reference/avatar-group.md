# Dracula · Avatar group · 頭像群組 · 头像组 · `main only`

Expand a group of initials to reveal the remaining members.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#avatar-group) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/patterns.blood#L137)

Use the [source package](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.en.md) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.avatar_group

```blood
pub fn avatar_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, names: [str], limit: u64)
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme colors from dracula.palette(app.dark).
- `key` (`str`) Stable ID within the parent.
- `names` (`[str]`) Member names in priority order.
- `limit` (`u64`) Maximum avatars before the overflow count.

## Usage

Pass full names in display order. Set the limit to 3 to show three avatars and a count of everyone else.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.avatar_group(mut v, p, "team",
    ["Ada Chen", "Ben Lee", "Chloe Wu", "Dan Park", "Eva Lam"], 3u64)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
