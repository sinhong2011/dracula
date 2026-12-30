# Toast

> Show a save confirmation that clears after 2.4 seconds.

Blood 0.0.26 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#toast) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/app.blood#L41)

## Installation

Run `dracula gallery` with the [CLI](https://sinhong2011.github.io/dracula/guide/installation) or [add the Git dependency](https://sinhong2011.github.io/dracula/guide/package).

## dracula.App.flash

```blood
pub fn App.flash<S>(mut app: App<S>, text: str, error: bool = false, ms: u64 = 2400)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `app` | `App<S>` | App instance that owns the message. |
| `text` | `str` | Message to display. An empty string clears it. |
| `error` | `bool` | Set true to mark the message as an error. |
| `ms` | `u64` | Duration in milliseconds. The default is 2400. Zero keeps it visible. |

## Usage

Call app.flash in update. In draw, show app.message with dracula.notice. A new message replaces the previous one.

Call this method in `update` on the mutable app.

```blood
app.flash("Your changes are saved")
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
