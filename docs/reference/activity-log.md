# Dracula · Activity log · 活動記錄 · 活动记录 · `main only`

Open the summary to see which files were read.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/#activity-log) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/conversation.blood#L36)

Use the [source package](https://github.com/sinhong2011/dracula/blob/main/docs/adoption.en.md) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.activity_log

```blood
pub fn activity_log<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, summary: str, steps: [str],
    open: bool, move toggle: Msg)
```

- `v` (`ui.View<Msg>`) Current view passed to draw.
- `p` (`Palette`) Theme palette from a.theme().palette(lang).
- `key` (`str`) Stable ID within the parent.
- `summary` (`str`) Disclosure label.
- `steps` (`[str]`) Steps in display order.
- `open` (`bool`) Whether details are visible.
- `toggle` (`Msg`) Message sent on activation.

## Usage

Toggle s.details on .Details. Keep each turn’s disclosure state separate.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.activity_log(mut v, p, "log", "Read 2 files",
    ["src/calendar.ts", "src/calendar.test.ts"], s.details, .Details)
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
