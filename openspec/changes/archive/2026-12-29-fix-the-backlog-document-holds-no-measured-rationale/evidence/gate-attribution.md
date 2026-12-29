# Gate attribution — the red step this change does not touch

Gate line, quoted from the one run (never re-run), full log in `evidence/gate.log`, printed output in
`evidence/gate-coverage-output.txt`:

```
LOOP-GATE: tests=67 failures=0 errors=1 (…) — failing: bash tools/check-gate-coverage.sh
```

The single error is `bash tools/check-gate-coverage.sh`, which printed
(`evidence/gate.log`, copied verbatim from the item's `gate.log`):

```
LOOP-GATE-COVERAGE: tracked=19535 named=19333 allowlisted=180 unnamed=22
```

The 22 unnamed paths in full:

```
.one-case.out
.one-case2.out
.s44.txt
.s48.txt
.s4888.txt
.s88.txt
.shard-run-1.out
.shard-run-2.out
.shard-run-3.out
.shard-run-3c.out
.shard-run-48.out
.shard-run-88.out
.shard3-declared.txt
.shard3-list.txt
.shard3-passed.txt
tools/check-device-attached.sh
tools/check-gate-coverage.sh
tools/check-store-metadata.sh
tools/gate-coverage-allow.txt
tools/gen-layout-table.sh
tools/store/link-play-graphics.sh
tools/store/publish-automotive-screenshots.sh
```

## Why this red predates this work and stays red after it

1. The gate measured the change's tree against the run's base, not a reset one —
   `LOOP-GATE-TREE: head=2a309685e0125b7b6708fc2aaf651ac4ad2247ef diff=0106f3a8e0b47679`
   (`evidence/gate.log`), and the gate's own machinery declines to attribute the red to the change:
   `LOOP-GATE-BASERED-UNMEASURED:bash tools/check-gate-coverage.sh — no clean tree at 2a309685e012 to measure it in, so its red stays with the item`.
2. The gate child's status capture of that tree (`evidence/gate-coverage-output.txt`, lines 191–193) shows the
   change's entire delta over the base:

   ```
    M guidelines/Backlog.md
    M guidelines/Backlog.why.md
   ?? openspec/changes/archive/2026-12-29-fix-the-backlog-document-holds-no-measured-rationale/
   ```

   Two modified tracked files plus the untracked change directory — exactly what `tasks.md` §2 plans. No tracked
   file added, none deleted, nothing else modified.
3. Neither modified file is in the 22-path unnamed list: `guidelines/Backlog.md` and `guidelines/Backlog.why.md`
   are named. So the change's own paths are green under this step, and every path the step reports unnamed sits
   unmodified since base `2a309685e012` — the 22 were already tracked and unnamed at base (red before this work),
   and the change removes or renames none of them (red stays after it).

The failing step therefore measures a pre-existing whole-tree naming backlog outside every path this change edits.
Waived with one clause, recorded by the run as `LOOP-GATE-WAIVED`, suite `LOOP-GATE-WAIVED-SUITE:
bash tools/check-gate-coverage.sh`.
