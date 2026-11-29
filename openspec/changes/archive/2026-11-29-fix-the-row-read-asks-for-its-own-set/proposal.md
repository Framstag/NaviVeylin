# The row's read asks for its own set

## Why

`sensors_issues_of_row` is the one read a check row is decided on: its condition list, the record it comments on and
the fingerprint lookup that says whether a return is that record or a second filing. Since `#1091` it no longer asks
for a fixed window — the constant 400 this item first observed is gone — but it still counts the **whole tracker** and
then filters the answer down to the row's label (`tools/sensors/lib.sh:477` on the base, `4ec25c07`;
`tools/issues/lib.sh:387`):

    window=$(issues_set_window all)
    gh issue list --state all --limit "$window" --json …,comments,…

Measured on this tree, 2026-11-29T11:09Z: `gh issue list --state all --limit 2000 --json number | jq length` → `775`,
and the registry declares `20` rows (`tools/sensors/sensors.json`). So one scheduled run asks the tracker twenty times
for every issue it holds, comments included — a read whose size the row does not own, growing with the tracker rather
than with the check, and bounded by nothing but `issues_set_covered`'s refusal.

Two things make this a defect of the row read rather than a tuning knob of the count:

- **the row's selection is already the label.** `sensors_label "$1"` is the whole selection (`#1091`'s own rule, and
  the row's declared scope). The window should be the size of the set that selection names, not of the set it is a
  subset of. A tracker three times this size costs every row three times the read for the same handful of items.
- **a refusal names the wrong set.** When the read comes back as full as its window, `issue-set-uncovered` states
  "the tracker reports 775 issue(s)" to a row that owns nine of them, so the refusal points the reader at a set the
  row never asked for.

Root cause, owning requirement and route:

- **root cause** — the count that sizes the row's window is taken over the tracker (`issues_set_window all`), while the
  read it sizes is taken over the row's label; a window larger than the set it must cover is not a coverage claim, it
  is a read of everything.
- **requirement** — `backlog-sensors`: "The row's own read asks for its own set" (added by this change; the requirement
  it replaces, "The row's own read covers the whole tracker", was added by `#1091` and is removed here, its scenarios
  carried over).
- **route** — `guidelines/BacklogTooling.md` §9, the rule that owns what a check reads and what its bound is.

## What changes

- `tools/issues/lib.sh` — `issues_set_count` takes a second argument, the label, and scopes the one GraphQL query by
  it (`labels: [$label]`); `issues_set_window` passes it through. Both callers that count the whole tracker call the
  one-argument form and are untouched.
- `tools/sensors/lib.sh` — `sensors_issues_of_row` counts the row's own label and asks the list for that window under
  the same label, so the window and the read are one set. `issues_set_covered` still refuses a read that fills it. The
  jq label filter stays as the second guard it is: a `gh` that answered past the label it was given still cannot hand
  a row another row's issue.
- `guidelines/BacklogTooling.md` §9 — the rule is rewritten from "the tracker's whole set" to the row's own set:
  count the label, scope the read by it, refuse a read that fills the window, and keep the label the whole of the
  row's selection.
- `tools/sensors/tests/sensor-cases.sh` — one case, `lib#theRowsItemsAreNotOnlyTheNewestPage`: a 402-item tracker
  whose two row-labelled items are its oldest, where the condition list, the fingerprint lookup and the refusal are
  asserted — the refusal stating the row's own count (`the tracker reports 1 issue(s)`), never the tracker's.

## Impact

Four files, no compiled file: the counter and its window helper (one optional argument each), the row read (one
function, two callers), the section that states the rule, and the case that guards it. Nothing outside
`tools/issues/lib.sh`, `tools/sensors/**` and that one section is touched. Mutation `8.39` stays the case's
falsification: it drops the read's `--label`, so a label-scoped window of two answers the tracker's newest two items —
neither of them the row's — and the condition-list assertion goes red.
