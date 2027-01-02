# Conversations and approvals

These components are available in the source tree ahead of the next release. From the Dracula repository, run `blood run daybook.main` and open Chat or Review. All examples use local state. See [Daybook](../examples/daybook/main.blood) for the model and message handlers.

Use a stable key for each message, activity or decision. Give each turn its own state, even when two turns have identical text. In these `draw` excerpts, `s` is the Daybook model, `p = a.theme().palette(s.lang)` supplies colors and localized control labels, and `width` is the available conversation width in points after padding. The app supplies the message text, task descriptions and choices in the user's language.

## Display a message and reveal its activity

```blood
dracula.chat_bubble(mut v, p, "m1", "When are we free?", .User, width)
dracula.activity_log(mut v, p, "m2-log", "Read 2 calendars",
    ["Work", "Personal"], s.details, .Details)
dracula.chat_bubble(mut v, p, "m2", "Thursday after lunch.", .Assistant, width)
```

`chat_bubble` wraps plain text and labels the speaker for assistive technology. To stream a reply, append text in the model and draw it with the same key. An empty message takes no space. Use [GenUI](genui.md) for richer content.

Handle `.Details` by toggling `s.details`. The disclosure animates in both directions and follows the current motion settings. With no steps the summary remains a label.

## Track work

```blood
dracula.task_list(mut v, p, "plan", [
    dracula.ChatTask { label: "Read the brief", state: .Done },
    dracula.ChatTask { label: "Draft the notes", state: .Running },
    dracula.ChatTask { label: "Check the dates" }
])
```

Tasks default to `.Pending`. The model can mark multiple tasks `.Running`. Only `.Done` contributes to the count, and `.Failed` remains visible. Use `dracula.task_row` for tasks the user can check off directly.

## Ask one question

```blood
dracula.question_card(mut v, p, "where", "Where should I save it?",
    ["This device", "Shared folder"], s.choice) { pick => .Choose(pick) }
```

Start with `choice: Option<u64> = .None`. In the `.Choose(dracula.RadioPick)` arm of `update`, store the zero-based answer index and move keyboard focus with it.

```blood
.Choose(pick) => {
    a.state.choice = .Some(pick.index)
    pick.focus(mut cmds)
}
```

Clear the selection if the answer order changes. Let the user confirm separately if the choice triggers an external action.

## Review a proposed edit

```blood
if s.decision is .None {
    dracula.approval_card(mut v, p, "edit", "Apply this edit?", "src/theme.ts", [
        dracula.DiffLine { number: 8, text: "const style = {" },
        dracula.DiffLine { kind: .Removed, number: 9, text: "  radius: 8" },
        dracula.DiffLine { kind: .Added, number: 9, text: "  radius: 12" }
    ]) { decision => .Decide(decision) }
}
```

`DiffLine.kind` defaults to `.Context`. Supply old line numbers for removals and new ones for additions. A zero number hides the gutter text. The card displays the supplied lines in order, including the change sign and an accessible description.

The buttons emit `dracula.Approval.Reject` or `.AllowOnce`. Daybook records the choice in `a.state.decision`. The card never edits files. In an application with pending operations, associate each message with a request ID, validate that the exact displayed edit is still pending and consume the decision once. Request fresh approval if the edit changes.

## Add a reply field

```blood
dracula.composer(mut v, p, "reply", "Write a reply", s.draft) { move event =>
    .Compose(move event)
}
```

Use a `ui.TextField` for `draft`. Apply `.Edit(change)` with `draft.apply_change(change)`. On `.Send`, read the draft and clear it after the application accepts the reply. Keep the draft while an input method is composing text.
