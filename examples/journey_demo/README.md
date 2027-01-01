# Test a task across a restart

Run this from a trusted Dracula checkout with Blood 0.0.30, the native CLI and
Python 3.10 or newer. Install PyYAML in the interpreter used by Dracula for
the YAML scenario. Fetch dependencies once before the first build.

```sh
python -m pip install PyYAML
dracula fetch
dracula ui-review journey --config journeys --scenario create-task
```

Add `--json` for machine-readable results. The review opens a headless Blood
window, focuses the task field, commits `完成 Dracula 開發`, and presses Enter.
It launches a second process in the same temporary directory to verify the
task survived. Each step includes a screenshot and the observed value.
The example also records timings for actions inside the Blood process.

To try a JSON-only scenario, run `dracula ui-review journey --scenario checklist`.
It checks a seeded list of 14 tasks, toggles the first checkbox, scrolls,
restarts and checks the reloaded completion count and saved file.

## Connect another app

1. Give the test harness its own Blood entry. Keep your app’s model, draw
   function and update handler. Use a dedicated working directory for data.
   Only the harness package needs `.Fs` for the protocol files.
2. Map scenario names to stable control IDs in [main.blood](main.blood).
   Use `dracula.testing.click`, `type_text`, `press` and `scroll` to send real
   Blood inputs. Check the resulting state in your assertions. For example,
   `count=1` reads the model, and `scrolled` reads the scene’s scroll offset.
3. Adapt [run.blood](run.blood) to load your fixtures on startup and save
   changes in the same directory. Use `dracula.testing.Step.parse` to read
   actions and `dracula.testing.step_result` to encode the outcome. Call
   `dracula.testing.screenshot` before the first action and after each step.
   This example sets `scene.prefer(.Instant)` for reproducible still images.
4. In [`.ui-review/journeys.json`](../../.ui-review/journeys.json), set
   `target.kind` to `native`. Set your screen’s `entry` to the harness entry
   and `scenario` to its YAML file relative to the configuration directory.
   The [create-task scenario](../../.ui-review/scenarios/create-task.yaml)
   uses a fixture with an empty `tasks.txt`.

## Native adapter protocol

The CLI runs a trusted executable with a disposable working directory. Read
and write relative to that directory. Keep real account data, network calls
and production paths out of the harness. The working directory is not a
security boundary.

Each launch reads `steps.txt`, a UTF-8 file with one record per line. The
three fields are a positive decimal step number, an action and a literal
argument. Separate fields with one tab. Arguments cannot contain tabs or
line breaks. The following example shows literal tabs.

```text
1	click	new-task
2	type	完成 Dracula 開發
3	press	Enter
4	expect	task-created
5	screenshot	after-create
```

The CLI handles `restart` and keeps step numbers across launches. If restart
is step 6, the next file can begin with `7`, `expect`, `task-persisted`.
Load the saved data and write `start.png` on every launch, including when
`steps.txt` is empty. The CLI also handles file assertions. It checks the
saved file after the executable returns, so place a file assertion at the
end of the scenario or immediately before a restart.

For step `N`, write `N.png` and `N.txt`. Use the parsed number for both
filenames. The screenshot label is for the report. A receipt starts with
`pass` or `fail`, optionally followed by a tab and the observed value, then
another tab and the elapsed integer milliseconds. Here timing includes the
action, any persistence and PNG creation.

Write both artifacts for the first failed assertion and stop with exit code
0 so the CLI can report that failure. A nonzero exit indicates a harness
failure such as an unreadable fixture or an unsuccessful screenshot.

## Task demo vocabulary

| Action | Accepted arguments |
| --- | --- |
| `click` | `new-task`, `add`, or `toggle:0` for the first task. Row indices start at zero. |
| `type` | Literal Unicode text for the focused field. |
| `press` | `Enter`, `Tab`, `Escape`, `Space`, `Backspace`, `Delete`, `Home`, `End`, the four `Arrow…` keys, `PageUp` or `PageDown`. |
| `scroll` | `list:120` or `list:-120` in logical points. The list must move. Seed ten or more rows to test this. |
| `expect` | `task-created`, `task-persisted`, `count=1`, `done=0`, `contains=完成 Dracula 開發`, `draft=…`, or `scrolled`. |
| `screenshot` | A label such as `after-create`. |

Seed `tasks.txt` with one task title per UTF-8 line. `contains` matches a
complete title and `done` counts checked rows. The app stores checked indices
in `done.txt`. On addition it writes the new count and final title to
`created.txt`. A later launch verifies both against the reloaded list before
`task-persisted` can pass. A seed file alone cannot satisfy that assertion.
