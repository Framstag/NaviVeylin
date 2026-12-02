# Fix: a full disk is not a red case

- LOOP-ROUTE: guidelines/BuildGate.md §2c

## Why

**Observed.** On 2026-12-02 a full-suite gate reported **34 of 610 cases failed** on a host whose filesystem was 97 %
used; every one of the sampled failures carried `printf: Schreibfehler: Der zugewiesene Plattenplatz (Quota) ist
überschritten` from a fixture's own write, and the same suite on the same tree passed 610/610 half an hour earlier at
a lower usage.

**The mechanism, in one sentence.** The suite measures nothing about the space its cases' fixtures write into and
tallies a case that could not write exactly as a case that misbehaved, so a full host reads as a change that broke —
in the count the summary puts first and in the status the caller reads.

**What the item delivers, in two independent halves.**

1. A floor read once, before the first case's process group: `selftest_free_kb` measures `df -Pk` under
   `LOOP_TMP_DIR` and `selftest_floor_refusal` ends the run at exit 2 when the reading is under
   `LOOP_SELFTEST_DISK_FLOOR_KB`, naming the figure, the path and the key — and refuses the same way when no reading can
   be taken. The recorded floor is 65536 KB (`tools/loop/loop.conf`), the whole selection's fixtures once: the largest
   fixture the loop suite writes is 102 400 B (`tools/loop/tests/cases/worktree.sh:568`) and the set is 610 cases, so
   610 × 100 KB = 61 MB rounded up. `0` is no floor (D16).
2. A case's own failure text is read for a write error (`selftest_write_error`, the German and the English text the
   measured failures carried), and such a case is printed as `FAIL <case> (environment: write error)`, counted apart in
   the summary, and a run whose *every* failure was the host's leaves by (2) rather than the red (1). Both are wired into
   the pool the run already prints from, so what a caller reads is the run's own line and the run's own status.

**The red test.** `driver#aRootUnderTheRecordedFloorIsRefused` and `driver#aCaseThatCouldNotWriteIsTheHostsFailure`
(`tools/loop/tests/cases/driver.sh`, declared and dispatched in `tools/loop/tests/loop-case-index.sh`) drive a nested
suite each and read the run, not the readers. Red on the base commit
`075b26b17d9cfa023050a177745b9b60a3f7286e` with the base's own `loop-selftest.sh` in the tree, and red on what the base
*does*: the nested run under a floor goes ahead and passes (`expected '2', got '0'`), the nested run whose case could not
write prints `FAIL stub#couldNotWrite` and leaves by 1 (`expected '2', got '1'`) — logs
`evidence/red-theFloor.log`, `evidence/red-theLine.log`, tallies `evidence/red-theFloor.xml` and
`evidence/red-theLine.xml` (`tests="1" failures="1"`).

**Surface.** `bash tools/loop/tests/loop-selftest.sh --list | wc -l` prints 612 on this tree — two cases added, and the
base's 610 is that count without the two rows `git diff 075b26b1 -- tools/loop/tests/loop-case-index.sh` adds; the two
bodies were rewritten by the rework, and no fixture was realigned. One key added to the profile, one rule added to the
owning guideline section, and the summary line's clause is asserted by `driver#aCaseThatCouldNotWriteIsTheHostsFailure`
rather than reported as a `NOTE:`.

**How it was measured.** The floor is derived, not guessed: `bash tools/loop/tests/loop-selftest.sh --list` prints 612
ids for this tree (610 on the base) and `tools/look.sh 'head -c 102400'` names the 102 400 B fixture — log
`evidence/floor-derivation.log`.

**Bounds it does not claim.** It cleans nothing up: it refuses before a run spends its budget on a failure it cannot
report honestly. It does not price the disk the way the wall clock is priced (#1146), and the 1.9 GB an item's Android
build tree keeps under `.pi/worktrees/loop/app/build` is named by the item and not touched here.

**Cost** — one `df` before the first case, one `grep` over a failed case's output, and no line of the hot path.
