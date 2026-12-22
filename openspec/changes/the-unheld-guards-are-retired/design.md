# Design — remove the rule, keep the reason, and keep the case in step

## Context

See `proposal.md` — Why. Constraints:

- **The census is the precondition.** Its three counts gate this change; below the 10 % threshold its predecessor
  archives as not-needed and this change stays unstarted.
- **A retired guard's case is the risk**: the suite is the only net a removal has, and a case whose *assertions* have
  to change is a statement that the behaviour was load-bearing.
- **The engine is five owner files** (`run-sh-is-split-along-the-stream`), so a retirement task edits one owner's rules
  and the selection stays narrow.
- **A guard's phrase is its own text**: the census reads the refusal's phrase out of the case bodies, so the record's
  `phrase` column is the same string, not a paraphrase.

## Goals / Non-Goals

Goals: a removal a reader can justify from the record, one owner per diff, and a case count that shrinks with the
rules. Non-goals: retiring a guard a shipped requirement demands; retiring a guard whose patron is open; rewriting a
case's assertions to make a retirement possible.

## Decisions

### D1 — The record is a committed table, one row per removed guard

Alternatives:

- **The commit message only** (rejected): a later reader looking for why a rule vanished searches 148 commits on
  `run.sh`.
- **A comment left where the guard stood** (rejected): a comment about a rule that no longer exists is the
  accumulation this change is meant to reverse.
- **A `why:` line in `layout.tsv`** (rejected): that table describes files and bounds; a retirement is an event with
  a date.

Chosen: `tools/loop/retired.tsv` with `date`, `issue`, `phrase`, `where`, `why`, `case`, and a case that refuses a row
missing the issue, the phrase or the case name.

### D2 — One owner's rules per task, and the case in the same diff

Alternatives:

- **One task per guard** (rejected): a task that removes 3 lines and one case is not reviewable against a census row,
  and the run's own accounting would count 40 tasks.
- **All retirements in one task** (rejected): a suite failure would name one case of forty, and the diff would have no
  theme.

Chosen: one task per owner file, each retiring that owner's unheld guards with their rows and their cases, ending
green on that owner's selection.

### D3 — A case whose assertions must change stops the retirement

Alternatives:

- **Change the case to fit** (rejected): that is how a load-bearing rule dies quietly — the case was the only thing
  saying the behaviour mattered.
- **Retire the guard and leave the case failing** (rejected): a red suite is not a retirement.

Chosen: file a finding and leave the guard. The rule is stated in the proposal and repeated in each task, because it
is the one judgement this change must not make silently.

## Risks / Trade-offs

- **A retirement was load-bearing on a path no case drives** → the full suite is the only net, so the retirement is
  one owner per task and the diff is reviewable; the design's D3 rule catches the case-assertion signal.
- **The record drifts from the tree** (a row for a guard that came back) → a case compares the record's `where` column
  against the engine and fails when a retired phrase reappears there.
- **The census and the tree disagree** (more retirements than the census counted) → recorded as a number in the
  evidence; an excess is a finding about the census, not a reason to add rows.

## Migration Plan

1. `retired.tsv` with its column rules and the two cases that read it (empty of data, green).
2. One task per owner: the leftovers, the evidence, the child, the entry, and `shared.sh` last.
3. Record the shrink and the row count.

Rollback: revert the commit — a retirement reverts with its task.

## Open decisions

none
