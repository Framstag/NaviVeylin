# Design — the run's six counts are derived once in the core

## Root cause

One mechanism: each reader of the state derived the same six counts from `.items[].result` and `.adopted` with its
own `jq` expression — six in `tools/loop/report.sh:147-158`, one in `tools/loop/state-run.sh:146` (live `show`), one
in `tools/loop/state-readers.sh:65` (`state.sh report`) — so there is no single derivation for a case to compare and
a change to one spelling stays invisible in the others.

## The single fix

Extend the existing `report` verb in `tools/loop/core/Report.java` with a counts shape that reads the state file
through `Json.java` and answers one JSON document with the six counts:

```
loop_core report --state <state-file> --counts
→ {"adopted":1,"blocked":1,"closed":2,"cut":1,"misdiagnosed":1,"skipped":1}
```

The three shell readers call it once and read its fields:

- `tools/loop/report.sh` replaces its six `jq` expressions with one core call and one `jq` projection of the
  returned document into the six variables.
- `tools/loop/state-run.sh` (`cmd_show`) and `tools/loop/state-readers.sh` (`cmd_report`) fetch the same document
  and hand it to their existing `jq` filter with `--argjson counts`, which prints `$counts.closed` and the other
  five instead of re-deriving them.

The printed lines keep their exact wording and ordering; only the source of the numbers moves.

## Alternatives eliminated

- **A shell helper in `lib.sh` deriving the counts once with `jq`.** Eliminated: the ownership rule in
  `guidelines/Backlog.md` ("The protocol's one owner is the core") puts values that cross between the engine's
  halves in the typed core, and the item
  names `core/Report.java`; a shell helper would still read an untyped document with `jq` and leave the core's
  fields unmodelled.
- **Keep the shell derivations and add only a comparison case.** Eliminated: the three derivations already agree
  on every state today, so a comparison case is green on HEAD and cannot be the red case; the defect is that one
  fact has several owners, and a case alone does not give it one.
- **Extend `State.java`'s existing `state counts` verb.** Eliminated: that verb answers the typed state's `verdict`
  vocabulary `closed, blocked, skipped, cut, refused, pending` and is pinned by
  `core#theAnswerIsOneJsonDocument`; the run report's six counts read the recorded `.result` vocabulary
  (`done`, `falsified`, `skipped`, `blocked`, `cut`) plus `adopted`. Reusing it would conflate two different
  documents and break the existing case.

## Blast radius

- `tools/loop/core/Report.java`: one new option pair (`--state`, `--counts`), one `counts(...)` reader and one
  `counts` shape; no existing report-answer shape changes.
- `tools/loop/report.sh`, `tools/loop/state-run.sh`, `tools/loop/state-readers.sh`: each now calls `loop_core
  report --counts`; `loop_core` is already in `lib.sh`. `shared.tsv` records the two new readers.
- `tools/loop/layout.tsv`: bounds raised for `report.sh`, `state-run.sh`, `state-readers.sh`,
  `tests/cases/report.sh` and `tests/loop-case-index.sh` where their line count grows, with the reason beside each
  number.
- No child, gate, landing or state-writing path changes; no state field is added or rewritten. The report's own
  `--from-events` crosscheck still reads its own record counts and compares them against these same six values.

## Rollback

Revert the change; the three shell readers return to their own `jq` expressions and the core's new counts shape
disappears. No on-disk state or archive is rewritten, so rollback loses nothing.
