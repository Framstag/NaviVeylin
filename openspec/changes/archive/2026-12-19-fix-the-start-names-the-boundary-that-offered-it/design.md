# Design — the start names the pre-screen boundary that offered its item

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

The boundary of a pre-screen pass exists only for the length of its `queue` write: `cmd_queue`
(`tools/loop/state-queue.sh:165-214`) replaces `.queue` and `.excluded`, while `.run.prescreen`
(`tools/loop/state-run.sh:336-345`) is written only when the boundary reading fails. `cmd_start`
(`tools/loop/state-item.sh:14-38`) therefore has no boundary to copy into `.current` or `.live[]`, and `cmd_show`
(`tools/loop/state-run.sh:120-162`) has none to print. A later reading replaces `.queue` and the answer to which
reading offered the item in flight is gone.

## The single fix

- `cmd_queue` accepts optional `--boundary-id <id>` and `--read-at <iso>` flags, falls back to
  `prescreen-$(now_epoch)-$$` and `iso_utc "$(now_epoch)"` when they are absent, and writes
  `.run.prescreen = {id: $id, at: $at}` beside `.queue` and `.excluded`.
- `prescreen.sh` takes `prescreen_id` and `prescreen_read_at` when the pass starts (after `loop_resolve`) and
  passes them to its `loop_state queue` write, so the recorded identifier belongs to that pre-screen pass and the
  timestamp is the moment it started reading rather than the moment the queue was written.
- `cmd_start` reads `.run.prescreen`'s `id` and `at` and writes `boundary: {id, at}` (or `null` when no reading is
  recorded) on `.current` and on the `.live[]` row it adds.
- `cmd_show` appends ` · offered by reading <id> at <at>` to its first (`#issue change · phase X`) line when
  `.current.boundary.id` is non-empty.

Alternatives eliminated by the evidence: deriving the boundary in `show` from the current `.queue` is eliminated
because a later queue replacement is exactly the case the item records; recording it only on the finished `.items[]`
row is eliminated because the question is about the item in flight; writing prose into a note is eliminated because
`show` prints it and the sibling boundary rule (#1489) selects on the structured fields.

## Blast radius

`tools/loop/state-queue.sh`, `tools/loop/state-item.sh`, `tools/loop/state-run.sh`, `tools/loop/prescreen.sh`;
their layout rows; `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` (one case);
`tools/loop/tests/loop-mutations.sh` (one mutation record); `guidelines/Backlog.recipes.md` section 7d (one
paragraph); the `agent-issue-loop` capability delta. The existing pre-screen failure record keeps its shape
(`failed`, `status`, `at`), and a successful reading now clears a prior failure by writing `{id, at}`. No other
state consumer changes.

## Rollback

Remove the `--boundary-id`/`--read-at` parsing and `.run.prescreen` write from `cmd_queue`, the pass identifier from
`prescreen.sh`, the `boundary` fields from `cmd_start`, and the show suffix from `cmd_show`; older states without
`boundary` keep printing exactly as before because the show suffix is gated on a non-empty id.
