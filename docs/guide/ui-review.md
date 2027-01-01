# Review UI changes

> Test a dismissal with and without motion, then compare two screenshots in an offline report.

Run these commands from a trusted checkout of [main](https://github.com/sinhong2011/dracula/tree/main) with the [native Dracula CLI](https://sinhong2011.github.io/dracula/guide/installation) on Windows or macOS. The v0.5.0 CLI predates UI review. Follow the [one-time setup](https://github.com/sinhong2011/dracula/blob/main/docs/ui-review.md#try-it-in-this-checkout) to install Python 3.10 or later, Pillow, Playwright and Chromium.

## Check the exit animation

These [two scenarios](https://github.com/sinhong2011/dracula/blob/main/.ui-review/config.json) stop a [streaming reply](https://sinhong2011.github.io/dracula/guide/genui) while its chart is loading.

```sh
dracula ui-review motion --screen "sse-stop,sse-stop-reduced"
```

Open the printed `index.html` file. In `sse-stop`, the reply should shrink and fade together, with its controls disabled during dismissal. In `sse-stop-reduced`, the reply should disappear immediately. Check both traces even if the final screenshots look identical.

## Compare a change

Capture the conversation after the user closes the comparison card. Copy the top-level `id` from the JSON result.

```sh
dracula ui-review capture --screen mixed-return --json
```

Edit the UI and rebuild any generated web assets. Use the same browser, fonts and machine for the second capture. Replace `BEFORE_ID` with the ID you copied. The comparison uses the latest capture as the new image.

```sh
dracula ui-review capture --screen mixed-return
dracula ui-review compare --baseline BEFORE_ID
```

Open the second report to inspect the highlighted pixels. The comparison leaves approved baselines unchanged. Review screenshots for private data before sharing. The [full UI review guide](https://github.com/sinhong2011/dracula/blob/main/docs/ui-review.md) covers native windows, tray menus and multi-step tests.
