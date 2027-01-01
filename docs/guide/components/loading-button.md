# Loading button

> Try a simulated download. Only the selected file shows progress. The other buttons stay in place until it finishes.

Blood 0.0.30 · [Interactive example](https://sinhong2011.github.io/dracula/gallery/?lang=en#loading-button) · [Source](https://github.com/sinhong2011/dracula/blob/main/pkg/dracula/loading.blood#L43)

## Installation

Use the [source package](https://sinhong2011.github.io/dracula/guide/adoption) for this example. The v0.5.0 downloads do not include it.

```sh
git clone https://github.com/sinhong2011/dracula.git
cd dracula/cli
blood build dracula_cli.main --release --frozen -o ../dracula
cd ..
./dracula gallery
```

## dracula.loading_button

```blood
pub fn loading_button<Msg>(
    mut v: ui.View<Msg>, p: Palette, key: str, text: str, working: str,
    state: LoadingState, tone: ActionTone, move msg: Msg, context: str = "",
)
```

| Parameter | Type | Description |
| --- | --- | --- |
| `v` | `ui.View<Msg>` | Current view passed to draw. |
| `p` | `Palette` | Theme colors from dracula.palette(app.dark). |
| `key` | `str` | Stable ID within the parent. |
| `text` | `str` | Label shown when ready or disabled. |
| `working` | `str` | Label beside the spinner. The button reserves space for both states. |
| `state` | `LoadingState` | Use .Ready to accept input, .Busy for the active job and .Disabled for actions that must wait. |
| `tone` | `ActionTone` | Choose .Primary, .Plain, .Quiet or .Danger. |
| `msg` | `Msg` | Message to start the job when the button is ready. |
| `context` | `str` | Optional text appended to the accessible name, such as a filename for repeated Download buttons. |

## Usage

Pass the active file ID to dracula.loading_state. In update, set s.downloading to .Some(id) when idle and clear it on success, error or cancellation. Use stable IDs if files can move.

This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.

```blood
let files = ["Notes.pdf", "Photos.zip", "Budget.csv"]
for id in 0u64..files.len() {
    v.row_ix(id, ui.Box { align: .Center }) { mut v =>
        dracula.paragraph(mut v, p, "name", files[id], .Body)
        let state = dracula.loading_state(s.downloading, id)
        dracula.loading_button(mut v, p, "download", "Download", "Downloading",
            state, .Primary, Msg.Download(id), files[id])
    }
}
```

[Desktop example](https://github.com/sinhong2011/dracula/blob/main/examples/gallery/main.blood) · [WASM example](https://github.com/sinhong2011/dracula/tree/main/web/gallery/app) · [All components](https://sinhong2011.github.io/dracula/llms.txt)
