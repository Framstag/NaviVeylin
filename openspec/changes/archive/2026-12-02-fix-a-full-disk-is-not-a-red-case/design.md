# Design — a full disk is not a red case

## Root cause

The suite's only reading of the host is its wall clock. Its cases' fixtures are writes, and nothing between the first
case and the summary asks whether those writes can land: `finish_case` (`tools/loop/tests/loop-selftest.sh:991`) takes
the case's exit status as its verdict, the pool prints `FAIL <case>`, the summary counts it, and the run leaves by (1).
A `printf` that failed for want of space is therefore indistinguishable — in the count, in the log and in the status —
from an assertion that failed, which is what makes a full host read as a change that broke.

## The single fix

Two readers, both in the suite and both before any verdict is printed:

1. **Space, once, before the first case.** `selftest_free_kb` reads `df -Pk` under `LOOP_TMP_DIR`;
   `selftest_floor_refusal` compares that figure with `LOOP_SELFTEST_DISK_FLOOR_KB` and answers the refusal line and the
   status (2), or nothing; its one caller stands beside the `mktemp` refusal that already leaves by the same status, so
   nothing of the run exists at that point. A reading that cannot be taken is the same refusal, because a run that went
   ahead would report what it could not write as what the change broke. `0` is no floor, the convention every other
   bound in this profile follows (D16).
2. **The case's own text, at its end.** `selftest_write_error` answers whether a case's output carries a filesystem
   write error, and `finish_case` takes that answer while the slot directory still exists — as one flag,
   `case_last_write_error`, because the caller reads it after the slot is removed and a reader after the removal reads
   nothing. The pool prints `FAIL <case> (environment: write error)`, the summary carries `selftest_environment_clause`
   with the host's count, and the run leaves by (2) when every failure was the host's and by (1) otherwise. One case the
   case itself broke keeps the red status, so a mixed run is still a red run.

## What the two cases observe

Neither case reads a reader. Each builds a nested suite — a copied tree, a stub cases file and a copied configuration,
 the shape `driver#aSetOverItsBoundRunsNothing` uses — and reads the run itself: the refusal's exit status and its line,
that no case's process group started, the selected case's `PASS`, the `FAIL <case> (environment: write error)` line, the
summary's clause, and the status the run leaves by. An assertion of the same rule against the reader alone is green on
a suite that never wired it in, which is what the first round of this change shipped and the review refused.

## The recorded floor

`LOOP_SELFTEST_DISK_FLOOR_KB=65536` (`tools/loop/loop.conf`). Derivation, not a round number: the largest fixture the
loop suite writes is 102 400 B (`tools/loop/tests/cases/worktree.sh:568`), the declared set is 610 cases on the base
(`bash tools/loop/tests/loop-selftest.sh --list`, 612 on this delta's tree), so the whole selection's fixtures once are
61 MB and the floor is that rounded up to 64 MB. The figure answers the question the pool actually asks — can every
case's fixture land? — and not "is this disk comfortable", which is a host's own business.

## Blast radius

- `tools/loop/tests/loop-selftest.sh` — three new readers, one clause function, one flag in `finish_case` taken before
  the slot directory is removed, one call before `mktemp`, one branch in the pool's failure line and one clause on the
  summary. The pool's printed text for a case with no environment failure is byte-identical to what it printed before.
- `tools/loop/loop.conf` — one key, one comment. A host that wants the old behaviour records `0`.
- `tools/loop/tests/loop-case-index.sh` — two rows and two arms.
- `tools/loop/tests/cases/driver.sh` — two bodies, no row (the rows of a group added today live in the declaration,
  as the last four `driver#` rows already do).
- `tools/loop/layout.tsv` — that file's bound, raised to 2260 lines by the two cases' own lines, which the
  `driver#noEngineFileExceedsItsBound` case reads.
- `guidelines/BuildGate.md` §2c — the rule, with its measurement.

No production code, no Gradle input, no spec outside `agent-issue-loop`. The gate for a `tools/loop/**` delta is the
whole suite, so the delta is measured by the whole set: `--list` prints 612 ids on this tree — the two rows this change
adds and the 610 they stand beside.

## Rollback

Revert the files above; the key is new and nothing reads it, so a host that keeps the configuration and drops the code
is a suite that behaves exactly as it did on the base.

## Alternatives the evidence eliminated

- **A retry of the failing case.** The same suite on the same host re-runs to the same result — the disk does not
  refill — and the item measured that both reactions a person has (re-run, repair the change) cost more than the check.
- **Refusing on a percentage of the filesystem.** 97 % of one disk is 20 GB and of another 200 MB; the figure that
  matters is the bytes a selection's fixtures need, which is what the floor records.
- **A floor per case, checked before each case starts.** It pays a `df` per case (610 of them) to learn what one reading
  at the top already answers: cases do not consume disk, their fixtures do, and the pool's peak is bounded by the set.
- **Deleting old scratch trees or the item's build tree to make room.** That is `tools/loop/loop-clean.sh`'s job and the
  item's own "does not clean anything up"; a refusal that also deletes is a check that cannot be reasoned about.
- **Reading the failure only in the English text.** The measured failures were German on a German host; the reader
  carries both, and the case asserts both.
