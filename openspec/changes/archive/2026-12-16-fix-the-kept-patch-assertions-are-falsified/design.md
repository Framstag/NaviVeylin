# Design

## Root cause

The set's records for `run#childWriteOutsideTheWorktreeIsNoted` all mutate the recording or the restore of the
outside write, and none mutates the kept patch itself, so the two assertions that read that patch (`run-3.sh:836`,
`:842`) are guarded by nothing: a run in which either arm stopped holding stays green.

## The fix

Two records, in the set's own format `label@fifo@file@case@desc@exprs` (`tools/loop/tests/loop-mutations.sh:17-23`).

- `1141.1` replaces the body of the untracked-path walk (`tools/loop/leftovers.sh:298`) with `: # the mutation copies
  no untracked path into the patch`, so the kept patch carries only the tracked half. The case reddens at
  `run-3.sh:836`, where the assertion names `+++ b/demo-owned.txt`.
- `1141.2` replaces the archive of `HEAD` (`run-3.sh:841`) with a copy of the tree the run left, so the arm at `:842`
  checks the patch against the tree #1127's comment says it must not be checked against. The case reddens at `:842`
  with `caller/demo-theirs.txt: No such file or directory`.

Both records are appended at the end of the `MUTATIONS` array, so no earlier line of the file moves and no citation
into it goes stale.

## Blast radius

One file, two records; no engine file, no case, no fixture, no layout row (the file's own length is not bounded by
`layout.tsv`). The gate for `tools/loop/**` is `tools/loop/tests/loop-selftest.sh`, which runs the cases and not the
mutation set; the set is exercised by `--check` and by the two `--only` runs the evidence quotes.

## Rollback

Delete the two records. Nothing else in the tree depends on them.

## Alternatives the evidence eliminated

- **The issue's first suggestion — delete the `git archive` line at `run-3.sh:841`.** Measured: the case stayed
  green over a full 13.1 s run, because `git apply --check` on an empty directory accepts the patch the fixture
  keeps (a creation hunk). A later re-run of the same record answered red in 0.3 s with no case log line, so the
  accounting of a record that mutates a case file is not stable in this tree; a record whose proof is a coin flip is
  not evidence, and the arm-level proof taken by hand (`evidence/manual-red-1141.2.log`) is what `1141.2` rests on.
- **Mutate the patch's prefixes in production (`--no-prefix`) so the patch no longer applies.** Rejected: the run
  re-applies the kept patch when it restores the caller's tree, so the run itself failed (`case log line 1: the run
  itself failed`) before the arm was read — a red for the wrong reason.
- **Delete the `+++ b/demo-owned.txt` assertion instead of guarding it.** Rejected: removing an assertion cannot
  redden a case, so no record shaped that way can be green under `--check` and red under the case.

## The owning guideline section

`guidelines/BuildEvidence.md` §4e states both rules this change applies — a new guard must fail against the
revision it claims to guard, and the assertion has to be the positive fact. Neither sentence owes an edit: the
rule was right and the tree did not apply it, so the record is the application. No other section states it.
