# Command bar

> Filter commands and run a local action.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#command-bar) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/command_bar.blood#L53)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.6.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula
blood run daybook.main
```

## dracula.command_bar

```blood
pub fn command_bar<Msg>(mut v: ui.View<Msg>, p: Palette, key: str, hint: str, bar: CommandBar,
    items: [CommandItem], send: |move CommandEvent| -> Msg)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme palette from a.theme().palette(lang). |
| `key` | `str` | Stable ID within the parent. |
| `hint` | `str` | Placeholder and accessible name. |
| `bar` | `CommandBar` | Query and active result. |
| `items` | `[CommandItem]` | Commands with stable IDs. |
| `send` | `\|move CommandEvent\| -> Msg` | Map CommandEvent to a message. |

## Usage

Handle .Run and .Dismiss in update. Pass other events to CommandBar.apply.

In `draw`, `s` is the Daybook model. Handle each message in `update`.

```blood
dracula.command_bar(mut v, p, "search", "Find a command", s.commands, [
    dracula.CommandItem { id: 1, title: "Files", icon: .Document },
    dracula.CommandItem { id: 2, title: "Settings", icon: .Gear }
]) { move e => .Command(move e) }
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/daybook/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
