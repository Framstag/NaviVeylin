# Design — the budget decision is one object

- LOOP-ROUTE: guidelines/Backlog.md §7

## The root cause

The shell decided and described in the same expression. `cmd_next` asked `jq` for a reason string
(`tools/loop/state.sh:383-392`, base `361c2c4f`), compared the string against `""` to learn whether a condition held,
and when none did, recomputed the remaining-time floor in a second `jq` pass and compared minutes in shell arithmetic
(`:403-421`). Nothing in the tree named the decision itself, so every later reader — the run's report, the tail, an
escalation — could only re-read the sentence.

## The single fix

One verb, one document. `tools/loop/core/Budget.java` answers

```json
{"decision":"stop|continue","reason":<string|null>,"item":<issue|null>,"resumeAt":<instant|null>}
```

from the recorded state plus the two counts the shell already resolved (`--streak`, `--floor-minutes`), and
`tools/loop/state.sh` reads `decision` from that object and prints the object's own `reason` or `item`. The five
conditions keep the order the shell's `if`-chain had (cap, deadline, empty queue, streak, floor), the reason strings
are the same sentences a project already reads, and the exit codes are unchanged: `LOOP_STOP` (3) on a stop, `0` with
the candidate on stdout on a continue, and the quota hold's `LOOP_HOLD` (6), which stays in the shell because it runs
the project's `LOOP_QUOTA_CMD` — a command, not arithmetic.

`--reason` and `--item` answer one field of the same decision, so a caller that wants a single value pays one `jq`
read of the object in `next` and no second decision anywhere else.

## Blast radius

- `tools/loop/state.sh` — `cmd_next` only. The function still owns `require_state`, the quota probe, the printed
  lines and the exit statuses; it no longer owns a number or a sentence.
- `tools/loop/core/Budget.java` (new), `LoopCore.java` (one arm), `CaseList.java` (one row),
  `tools/loop/tests/loop-case-index.sh` (one dispatch arm), `tools/loop/tests/loop-cases.sh` (one case body), and
  `tools/loop/tests/loop-mutations.sh` (its falsification, record `1120.1`).
- Nothing else reads the reason text: the four shipped stop cases (`state#nextHonoursEveryStopCondition`,
  `state#theStreakIsTheRecordedCount`, `state#floorIsDerivedFromTheFinishedItemsWallTimes`,
  `state#floorWithNoHistoryIsTheConfiguredMinimum`) drive `state.sh next` and stayed green with no body changed.

## The owning guideline section owes no edit

The section this change routes to (section 7 of `guidelines/Backlog.md`) already states the rule it applies — one JSON
document per verb, the fields named in one place rather than spelled in a `jq` expression at each call site — and this
diff is the first caller to obey it for the question between items. Its text needed no change to say so, which is the
one predicate of this change's own review this delta answers with "owes none" rather than with a hunk.

## Rollback

Revert the seven files; the shell's `cmd_next` returns as it stood at `361c2c4f` and the core loses one verb. No state
field is added, so a state a run wrote under this change is read by the old shell unchanged.

## Alternatives the evidence eliminated

- **A `jq` fragment in `lib.sh` shared by `next` and its readers.** *Eliminated*: the sentence and the decision stay
  one string, which is the defect; and `jq` cannot answer a typed `decision` a script can branch on without the same
  prose comparison.
- **Answering only the reason from the core, and keeping the floor's arithmetic in shell.** *Eliminated*: the floor is
  one of the five conditions and its inputs are in the same state document; splitting it would leave two owners of one
  rule and keep the `-lt` comparison the item names.
- **A second core call for the candidate (`--item`).** *Eliminated*: a phase pays one JVM start, not one per value
  (design D2 of `the-bounds-spend-and-budget-are-typed`), and the candidate is a field of the same decision.
- **Printing `resumeAt` from `next`.** *Eliminated as out of scope*: no caller reads it today and the item's scope
  says `next` prints what it printed; the field is carried so the report and the tail can read it without a second
  decision.

## Open decisions

None

The alternatives this change rejected are recorded above, with the evidence that rejected them; nothing here needs a
person's word before an unattended worker takes it.
