---
name: dracula
description: Build, extend, debug and test Dracula desktop applications written in Blood. Use for Dracula components, window and tray lifecycles, localization, native and WebUI integration, workspace upgrades and packaging.
---

# Developing a Dracula app

Identify the workspace containing `workspace.blood`. A scaffolded app has `app/package.blood`. Adopted projects may define the entry at the root. Check the toolchain pin and the actual dependencies before using an API. In the framework checkout, consult `examples/` and run the local executable. In a generated project use the installed `dracula` executable.

## Find the right API

Read the local `llms.txt` index or use `dracula docs`. Choose the component's individual Markdown page for its signature, example and release availability. The full offline reference is available through `dracula docs --full`. For an API newer than the published version, verify the signature in `pkg/dracula` or the project's pinned source. Keep user changes to vendored packages intact.

## Implement and verify

- For changes to a view, follow the model and action handling in the existing app. Keep stable widget IDs across renders. Scope loading and focus to the affected item. Check keyboard navigation and reduced motion.
- Follow the existing locale and palette. Keep English, Traditional Chinese and Simplified Chinese strings together, including tray labels. Let the system resolve font fallback.
- Use `dracula add` to enable packages in managed projects. Review the manifest and lockfile diff. A shared `pkg/*` member already includes the feature directory.
- Treat generated or remote HTML as untrusted. Reserve `AppPage.trusted` and privileged bridge methods for bundled application code. Check the contract and assets after changes.
- Start with `dracula check` and `dracula lint`. In generated apps use `dracula test app --vm -k TEXT` for a pure test. Run `dracula test` for host effects and before shipping. Check live platform behavior on the target OS when a change involves native input, WebViews or the tray.
- Use `dracula build --profile` to separate compile time from link time. Prefer `dracula cache clean --dry-run` when investigating cache use.
