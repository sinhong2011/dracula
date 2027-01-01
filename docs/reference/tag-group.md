# Dracula · Tag group · 標籤群組 · 标签组 · `main only`

Combine several tags or turn each one off independently.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#tag-group) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/forms.blood#L156)

Use the [source package](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.en.md) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.tag_group

```blood
pub fn tag_group<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], selected: [bool], pick: |u64| -> Msg)
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme colors from dracula.palette(app.dark).
- `key` (`str`) Stable ID within the parent.
- `labels` (`[str]`) Short tag names in display order.
- `selected` (`[bool]`) One selection flag for each tag.
- `pick` (`|u64| -> Msg`) Map a zero-based tag index to a message.

## Usage

Keep one Boolean per label in the same order. Toggle just the flag at the index returned by pick.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
dracula.tag_group(mut v, p, "tags", ["Design", "Code", "Docs"],
    s.tags) { index => Msg.Tag(index) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
