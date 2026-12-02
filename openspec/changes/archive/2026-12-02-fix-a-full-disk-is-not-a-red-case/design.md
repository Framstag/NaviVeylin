# Design — a full disk is not a red case

## Root cause

The suite's only reading of the host is its wall clock. Its cases' fixtures are writes, and nothing between the first
case and the summary asks whether those writes can land: `finish_case` (`tools/loop/tests/loop-selftest.sh:991`) takes
the case's exit status as its verdict, the pool prints `FAIL <case>`, the summary counts it, and the run leaves by (1).
A `printf` that failed for want of space is therefore indistinguishable — in the count, in the log and in the status —
from an assertion that failed, which is what makes a full host read as a change that broke.

## The single fix

Two readers, both in the suite and both before any verdict is printed:

1. **Space, once, before the first case.** `selftest_free_kb` (`:312`) reads `df -Pk`; `selftest_floor_refusal` (`:337`)
   compares that figure with `LOOP_SELFTEST_DISK_FLOOR_KB` and returns a refusal — the line and the status (2) — or
   nothing; `selftest_scratch_floor` (`:355`) is the one caller and leaves the run by `exit 2` at the point the suite
   already reserves its scratch tree, beside the `mktemp` refusal that leaves by the same status. A reading that cannot
   be taken is the same refusal, because a run that went ahead would report what it could not write as what the change
   broke. `0` is no floor, the convention every other bound in this profile follows (D16).
2. **The case's own text, at its end.** `selftest_write_error` (`:315`) answers whether a case's output carries a
   filesystem write error; `finish_case` records that answer per slot (`case_slot_env`, `:391`); the pool asks
   `selftest_failure_line` (`:319`) for the line, so the host's failure is named as the host's; the summary counts them
   apart; and `selftest_failure_status` (`:328`) leaves by (2) when every failure was the host's, (1) otherwise. One case
   the case itself broke keeps the red status, so a mixed run is still a red run.

## The recorded floor

`LOOP_SELFTEST_DISK_FLOOR_KB=65536` (`tools/loop/loop.conf`). Derivation, not a round number: the largest fixture the
loop suite writes is 102 400 B (`tools/loop/tests/cases/worktree.sh:568`), the declared set is 610 cases on the base
(`bash tools/loop/tests/loop-selftest.sh --list`, 612 on this delta's tree), so the whole selection's fixtures once are
61 MB and the floor is that rounded up to 64 MB. The figure answers the question the pool actually asks — can every
case's fixture land? — and not "is this disk comfortable", which is a host's own business.

## Blast radius

- `tools/loop/tests/loop-selftest.sh` — three new readers, one refactor of the two lines the pool printed inline, one
  array declaration, one call before `mktemp`. The pool's printed text for a case with no environment failure is
  byte-identical to what it printed before, and `selftest_failure_line` is what the two existing shapes now come from.
- `tools/loop/loop.conf` — one key, one comment. A host that wants the old behaviour records `0`.
- `tools/loop/tests/loop-case-index.sh` — two rows and two arms.
- `tools/loop/tests/cases/driver.sh` — two bodies, no row (the rows of a group added today live in the declaration,
  as the last four `driver#` rows already do).
- `guidelines/BuildGate.md` §2c — the rule, with its measurement.

No production code, no Gradle input, no spec outside `agent-issue-loop`. The gate for a `tools/loop/**` delta is the
whole suite, so the delta is measured by the same 610 cases every other loop change is.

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
