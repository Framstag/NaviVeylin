# Proposal — a core verb lands in one small change that keeps the boundary

## Why

**Measured 2026-12-31 on the committed tree.** The loop's typed core exists — 11 Java classes, 3 210 lines, 11 verbs,
22 `core#` cases in 5 s — yet the protocol still lives in shell and `jq`:

- **~218 `jq` call sites** remain across `tools/loop/` (`report.sh` 76, `prescreen.sh` 60, `state-*.sh` 56, `lib.sh`
  16, `run.sh` 8), over untyped JSON; a rename is still proven by the suite or a device run, not a compiler.
- The changes that would fix this are **seven open changes, 0 of 124 tasks done**, opened 2026-12-18/22 and given
  serial dependencies: `loop-protocol-core-in-java` (32), `run-event-stream-is-typed` (27),
  `the-bounds-spend-and-budget-are-typed` (23), `the-print-sites-are-converted` (20),
  `the-unheld-guards-are-retired` (16), `the-run-state-is-typed` (6), `the-loop-cases-move-to-the-unit-side` (6).
  Several name each other ("lands after the core", "lands last"), and `#895`'s epic was closed `fixed-by` while its
  children sat unstarted.
- Meanwhile the shell engine receives daily fixes: 125 of 322 December commits touching `tools/loop` are fix/repair
  subjects, and each fix adds shell the rewrite would then have to absorb.

A 124-task interdependent rewrite cannot land under a running loop. The typed seam already exists; what is missing is
a landing order that finishes one verb at a time.

## What Changes

- **One verb, one script, one change.** A change makes exactly one script call one existing core verb for one
  computation and removes that computation's shell/`jq` path. The script keeps its command line, exit codes and human
  output; a `tools/loop/tests/loop-selftest.sh --group <that script>` run on the unchanged cases is the proof.
- **No successor dependency.** A slice that cannot land green on its own is split further, not sequenced. The rule
  replaces the "lands after" chain of the seven stalled changes.
- **First slice, named here**: `tools/loop/report.sh`'s spend lines (the 76 `jq` sites) read the existing `Spend`
  verb, with its `report#` cases unchanged; the remaining scripts follow as their own changes, measured by the `jq`
  count per script.
- **The stalled changes retire or reshape as slices land**: `the-run-state-is-typed`, `run-event-stream-is-typed` and
  `the-bounds-spend-and-budget-are-typed` are re-cut into per-script slices; a slice that has already landed closes
  the matching stalled change with evidence naming the slice's commit.
- **Scope**: `tools/loop/**` only — the script, any core verb it calls, its cases and the `layout.tsv` restatement. No
  app code, no dependency, no build change, no profile key, no device.
- **Additive to the engine's behaviour, narrow to the protocol**: a slice moves where a value is computed, not what it
  says. Rollback: revert the slice's commit; the shell computation returns.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

- `agent-issue-loop`: one ADDED requirement — a protocol verb moves to the core in one change that keeps the
  boundary.

## Impact

- First slice: `tools/loop/report.sh` (the 76 `jq` spend sites), `tools/loop/core/Spend.java`, the `spend` verb call
  path in `report.sh`, `tools/loop/tests/cases/report.sh`, `layout.tsv` restatement.
- Process: `openspec/changes/the-run-state-is-typed`, `run-event-stream-is-typed`,
  `the-bounds-spend-and-budget-are-types`, `loop-protocol-core-in-java` — re-cut or closed as slices land.
- Guidelines: `guidelines/Backlog.md` §7 ("The protocol's one owner is the core") and `guidelines/Backlog.recipes.md`
  §7c state the one-slice landing rule.
- Gate: `tools/loop/tests/loop-selftest.sh --group report --group core`, then the full suite once. No Gradle build
  and no device check are owed.

surface: 1 script and its 76 `jq` call sites, 22 `core#` cases and 62 `report#` cases; counted with
`grep -c 'jq ' tools/loop/report.sh && bash tools/loop/tests/loop-selftest.sh --list | grep -c '^report#'`
