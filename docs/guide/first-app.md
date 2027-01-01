# Build your first app

> Run a counter, trace a button click and change the increment from one to two.

Once [the CLI is installed](https://sinhong2011.github.io/dracula/guide/installation), choose a directory where `Counter` does not yet exist. The `minimal` template includes a working counter and a test.

## Run the counter

```sh
dracula new Counter --template minimal
cd Counter
dracula dev
```

Click **Add one** twice. Change the language and theme. The number should stay at **2** until you click **Reset**.

All 14 templates include `llms.txt` and `.agents/skills/dracula/SKILL.md`. From a second terminal, use `dracula docs --full` to look up APIs while the counter runs.

## Follow a click

Open `app/main.blood`. These excerpts are already in the [generated app](https://github.com/sinhong2011/dracula/blob/v0.6.0/examples/minimal/main.blood). The model holds the count and language. Each variant of `Msg` names an action the app can handle.

```blood
@derive(Copy)
struct Model { count: u64 = 0, lang: dracula.Locale = .En }

@derive(Copy)
enum Msg { Add, Reset, Theme, Language(dracula.Locale) }
```

Inside `draw`, the [button](https://sinhong2011.github.io/dracula/guide/components/button) has a stable key, `"add"`. The label changes with the language, but the button always sends `Msg.Add`.

```blood
dracula.action(mut v, p, "add", dracula.tr(lang, "Add one", "加一", "加一"), .Primary, Msg.Add)
```

The handler changes only the state that the message affects. The next draw reads `app.state.count` to display the new number.

```blood
fn update(mut app: dracula.App<Model>, move msg: Msg, mut _cmds: ui.Cmds<Msg>) {
    match msg {
        .Add => app.state.count += 1
        .Reset => app.state.count = 0
        .Theme => app.dark = !app.dark
        .Language(next) => app.state.lang = next
    }
}
```

## Change the increment

In `update`, change `.Add => app.state.count += 1` to `.Add => app.state.count += 2`. In `draw`, replace the button line with this one so its label matches its behavior in all three languages.

```blood
dracula.action(mut v, p, "add", dracula.tr(lang, "Add two", "加二", "加二"), .Primary, Msg.Add)
```

Save the file. A successful build restarts the app at zero. Click **Add two** twice to reach **4**. If compilation fails, `dracula dev` keeps the last working window open while you fix the error.

## Update the test

In `app/main_tests.blood`, change `app.state.count == 1` to `app.state.count == 2`. The test sends one `Add` message before switching the theme and language. Leave the reset assertion at zero.

Stop `dracula dev` with Ctrl+C, then run the tests from the project directory.

```sh
dracula test
```

Keep `dracula.lock` and `package.lock` in version control so other developers can reproduce the build.
