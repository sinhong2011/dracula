# Calendars, tasks and usage rings

Use [the calendar controls](../pkg/dracula/planner.blood) and [task rows](../pkg/dracula/planner_tasks.blood) with a palette and a model that your application owns. These additions are available in the source checkout after v0.6.0. They require no platform-specific calendar service.

## Share one date between the week and month

The example uses the neutral light theme. Swap `.Light` for `.Dark` or `.Darcula` to keep the same layout. Pass `.ZhHant` or `.ZhHans` to localize the controls. The application supplies event names, times and other personal content.

```blood
@derive(Copy)
struct Schedule {
    date: dracula.PlanDate = dracula.PlanDate { year: 2026, month: 10, day: 14 }
    minutes: i32 = 30
    prepared: bool = false
    reviewed: bool = false
}

@derive(Copy)
enum ScheduleMsg {
    Pick(dracula.DatePick)
    Duration(i32)
    Prepare
    Review
}

fn draw_schedule(s: Schedule, mut v: ui.View<ScheduleMsg>) {
    let p = dracula.Theme.Light.palette(.En)
    v.col("schedule", ui.Box.col(10.0)) { mut v =>
        dracula.week_strip(mut v, p, "week", s.date, [1.0, 0.8, 0.4]) { pick => .Pick(pick) }
        dracula.calendar(mut v, p, "month", s.date, [0.2, 0.5, 1.0]) { pick => .Pick(pick) }
        dracula.duration_picker(mut v, p, "length", [15, 30, 45, 60], s.minutes) { n => .Duration(n) }
        dracula.task_row(mut v, p, "proof", "Prepare the proof", s.prepared, .Prepare)
        dracula.agenda_row(mut v, p, "review", dracula.AgendaItem {
            time: "13:00", title: "Design review", detail: "${s.minutes} min", done: s.reviewed
        }, .Review)
        dracula.usage_ring(mut v, p, "time", "Time", 0.62, p.accent)
    }
}

fn update_schedule(mut s: Schedule, move event: ScheduleMsg, move cmds: ui.Cmds<ScheduleMsg>) -> ui.Cmds<ScheduleMsg> {
    match event {
        .Pick(pick) => { s.date = pick.date; pick.focus(mut cmds) }
        .Duration(n) => s.minutes = n
        .Prepare => s.prepared = !s.prepared
        .Review => s.reviewed = !s.reviewed
    }
    cmds
}
```

The progress and workload arrays above are sample data. In a live app, load them for the selected week and month. Week entries begin on Monday, including weeks that span two months. Month entries begin on day one. Values are fractions from 0 to 1. Missing and nonfinite entries count as zero. Passing an empty month slice hides the workload legend.

## Pick the right size

| Control | Height in points | Behavior |
| --- | ---: | --- |
| `week_strip` | 58 | Seven daily progress rings. Allow at least 238 points of width. |
| `calendar` | 308 | Four to six rows, month navigation and an optional workload legend. |
| `calendar_compact` | 206 | Same arguments and date actions, smaller cells, no legend. |
| `duration_picker` | 36 | Positive minutes in caller order. Repeated presets appear once. |
| `task_row` | 36 | A single switch target with an animated completion line. |
| `agenda_row` | 64 | A time badge, title, optional detail and completion switch. |
| `usage_ring` | 96 | 78 points wide. The short name appears inside the ring, the percentage below. |

Keep each task's key stable when reordering. Duplicate titles are safe when their keys differ. Long event text is clipped within its column, with the complete label available to assistive technology.

## Date and keyboard behavior

`PlanDate` uses Gregorian years 1–9999 and one-based months and days. `normalized()` clamps invalid values, `weekday()` returns Monday as 0 and Sunday as 6, and `add_months(offset)` clamps the day to the destination month. The application decides which time zone determines today.

Arrow keys step through dates. Up and Down move a week. Home and End choose Monday and Sunday. Page Up and Page Down change months. Keep `pick.focus(mut cmds)` in the update handler so keyboard focus follows the date across page boundaries. The two month arrows keep focus on the pressed button for repeated use.
