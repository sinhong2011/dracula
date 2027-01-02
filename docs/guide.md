# Introduction

> Build native desktop apps for Windows and macOS in Blood.

Try the [auto-save switch](https://sinhong2011.github.io/dracula/guide/components/switch) in your browser, then build a desktop counter that keeps its value when you change the language or theme.

## Start a project

1. [Install the CLI](https://sinhong2011.github.io/dracula/guide/installation) and check your native build tools with `dracula doctor`.
2. [Build your first app](https://sinhong2011.github.io/dracula/guide/first-app) from the `minimal` template. Follow a button click from the view to the state update.
3. Explore the [component gallery](https://sinhong2011.github.io/dracula/gallery/?lang=en). Each example includes a live preview, the Blood code and a parameter reference.

Already have a Blood project? The [integration guide](https://sinhong2011.github.io/dracula/guide/adoption) shows how to add Dracula to your workspace.

## How a window works

Your `Model` holds the data. The `draw` function reads it and builds a view. A control sends a message when someone interacts with it, and `update` changes the model. Dracula handles the window, input and transitions.

The [task list](https://github.com/sinhong2011/dracula/blob/v0.6.0/examples/starter/main.blood) puts these pieces together. Try [text input](https://sinhong2011.github.io/dracula/guide/components/field) or [tabs](https://sinhong2011.github.io/dracula/guide/components/tabs) to see how other controls fit the same pattern.

## Choose a version

The [v0.6.0 release](https://github.com/sinhong2011/dracula/releases/tag/v0.6.0) includes 52 gallery examples. Run `dracula gallery` to explore them on your desktop or `dracula docs --full` to read the offline reference.

The source tree adds 13 unreleased examples, including the [approval card](https://sinhong2011.github.io/dracula/guide/components/approval-card), [command bar](https://sinhong2011.github.io/dracula/guide/components/command-bar) and [calendar](https://sinhong2011.github.io/dracula/guide/components/calendar). Run `blood run daybook.main` from the Dracula repository to try them together.

[Try Daybook with native UI](https://sinhong2011.github.io/dracula/guide/daybook) to mix WinUI 3 controls or macOS Liquid Glass with the same Blood planner.
