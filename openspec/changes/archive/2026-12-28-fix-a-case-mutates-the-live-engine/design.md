# Design: fix-a-case-mutates-the-live-engine

## Root cause

`mutation#aSetOverItsBudgetIsRefused` (`tools/loop/tests/cases/mutation.sh:29`) runs the mutation harness in
apply mode. Before this change its second invocation (`tools/loop/tests/cases/mutation.sh:50`) named
`--engine "$LOOP_ENGINE"` and no `--check`, and `apply_mutation` in `tools/loop/tests/loop-mutations.sh` is
`sed -i` on the file the record names. The apply therefore rewrote the live `tools/loop/state.sh` while the
suite's pool (`tools/loop/tests/loop-selftest.sh`, the fork pool) ran sibling cases. A sibling that read or
executed `state.sh` in that window saw a truncated file — the recorded signature was
`tools/loop/state.sh: line 1765: unexpected EOF while looking for matching "` — and failed. Run alone,
nothing read the file in the window, so every name passed alone.

## The single fix

- The case copies the engine into its own scratch tree (`engine="$d/engine/tools/loop"`,
  `tools/loop/tests/cases/mutation.sh:45`–`49`) and passes `--engine "$engine"`
  (`tools/loop/tests/cases/mutation.sh:50`). The apply now writes to the copy; the live tree is untouched.
- A new case `mutation#theLiveEngineIsNeverTheTarget` reads every case file under
  `tools/loop/tests/cases/` and refuses an invocation of `loop-mutations.sh` that names `$LOOP_ENGINE` as its
  engine without `--check`, so the mechanism cannot come back through a later case.

## Blast radius

One case file (`tools/loop/tests/cases/mutation.sh`), its dispatch arm (`tools/loop/tests/loop-case-index.sh`),
the layout bounds (`tools/loop/layout.tsv`), the owning guideline section
(the owning guideline section, named as the route above) and the shipped requirement
(`openspec/specs/agent-issue-loop/spec.md`). No engine script's behaviour changes; the change is confined to
the suite's own cases.

## Rollback

Reverting the three case edits restores the pre-change suite byte for byte; there is no stored state and no
migration.

## Alternatives the evidence eliminated

- **A guard that runs the fast tier twice and compares the failing sets** (the shape the item sketched): the
  fast tier is 305 cases and hundreds of seconds, so a case that runs it twice is unaffordable inside the
  suite and is itself the flake it means to catch. A structural read of the case files is seconds and names
  the mechanism directly.
- **A behavioural guard that runs the case and compares the live engine's hash before and after**: to be red
  it must let the apply run against the live engine, so a regression would tear the tree inside the run that
  proves it — the guard would damage what it guards. The read-only scan cannot.
- **Refusing the engine in `loop-mutations.sh` when it is the live tree**: the harness is *meant* to apply
  records to the live tree in normal revert-checks (`tools/loop/tests/loop-mutations.sh` is the run's own
  mutation tool), so the refusal belongs to the case, not the harness.
