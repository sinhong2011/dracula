# Menu

> Choose a language for this preview. The documentation stays in your current language.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#menu) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/menu.blood#L47)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.menu

```blood
pub fn menu<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, labels: [str], state: MenuState,
    spec: MenuSpec, send: |MenuChange| -> Msg,
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `labels` | `[str]` | Options in display order. Keep the same order when translating them. |
| `state` | `MenuState` | Tracks the selected index and whether the menu is open. |
| `spec` | `MenuSpec` | Position and width in points. By default the trigger is centered horizontally. |
| `send` | `\|MenuChange\| -> Msg` | Wrap each MenuChange in an app message. |

## Usage

Store dracula.MenuState in your model. Handle Msg.Menu(change) with dracula.update_menu(mut app.state.menu, mut cmds, change). Use ↑ and ↓ to move, Enter to select and Escape to cancel.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
v.stack("picker", ui.Box.fixed(220.0, 166.0)) { mut v =>
    dracula.menu(mut v, p, "language", ["English", "繁體中文", "简体中文"],
        s.menu, dracula.MenuSpec {}) { change => Msg.Menu(change) }
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
