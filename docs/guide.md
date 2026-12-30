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

The [task list](https://github.com/sinhong2011/dracula/blob/main/examples/starter/main.blood) puts these pieces together. Try [text input](https://sinhong2011.github.io/dracula/guide/components/field) or [tabs](https://sinhong2011.github.io/dracula/guide/components/tabs) to see how other controls fit the same pattern.

## Choose a version

The [v0.5.0 release](https://github.com/sinhong2011/dracula/releases/tag/v0.5.0) includes 16 gallery examples. The online gallery and the `main` branch have 52. Check the version on a component page before copying its code into a released project.
