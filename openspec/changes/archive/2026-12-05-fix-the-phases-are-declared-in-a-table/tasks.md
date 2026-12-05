# Tasks — the phases table is declared, read and policed

- LOOP-ROUTE: guidelines/Backlog.md §7

## 1. The table

- [x] 1.1 `tools/loop/phases.tsv` beside `layout.tsv`: the six columns as `layout.tsv` writes its own header, and the
      eleven rows the item's recorded decision fixes (`2026-12-04T23:00:23Z`, Option 1) — `pre-screen` at 1 and 2,
      `worktree` at 3, `item` at 4, 5 and 6, `commit` at 7, 8, 9 and 11 (the last one `worktree base gate`), `gate` at
      10, every owner a file that holds the body.
- [x] 1.2 Verify: the table's rows are the entry's phase lines — `driver#theSourceOrderIsDeclared`'s first assertion
      (`evidence/cases-1.log`) refuses a table that misses a site, a row whose order is not its position, or a name the
      entry prints elsewhere, so a green run is eleven rows agreeing with eleven sites.

## 2. The readers

- [x] 2.1 `phases_rows`, `phases_sites`, `phases_row_refusals`, `phases_owner_refusals`, `phases_order_refusals` in
      `tools/loop/tests/loop-cases.sh`, beside the `layout_*` readers, each answering one line per disagreement.
- [x] 2.2 Verify: `bash -n tools/loop/tests/loop-cases.sh` and
      `tools/look.sh 'phases_sites' --path tools/loop/tests/loop-cases.sh` name the readers and their callers.

## 3. The three structural cases, read in both directions

- [x] 3.1 `driver#everyEngineScriptIsInTheTable` gains the row count against the entry's own phase lines and the owner
      check, with a fixture that refuses a phase line with no row and a row owned by the entry.
- [x] 3.2 `driver#anOwnedFunctionIsInItsOwnersFile` gains the body behind an owner, with a fixture whose owner holds no
      function.
- [x] 3.3 `driver#theSourceOrderIsDeclared` gains `order` against the entry's `progress` sites, with fixtures for an
      order that is not the row's position and a name the entry prints at another site.
- [x] 3.4 Each of the three declares `tools/loop/phases.tsv` in its `# files:` line.
- [x] 3.5 Verify green: `evidence/cases-1.log` (`PASS` ×3) and
      `driver#everyCaseDeclaresTheFilesItCanReach`, `driver#aKindIsEmittedOnlyByItsOwner` unaffected — `evidence/cases-2.log`.

## 4. The falsification, one record per structural case

- [x] 4.1 `1183.1`, `1183.2` and `1183.3` in `tools/loop/tests/loop-mutations.sh`, one per case, each mutating
      `tools/loop/phases.tsv` only.
- [x] 4.2 Verify: `bash tools/loop/tests/loop-mutations.sh --files tools/loop/phases.tsv` — `selected 3 of 502`,
      `red-when-mutated: 3 · not-noticed: 0 · restore-failures: 0`, `evidence/mutations.log`.

## 5. The bounds this change spends

- [x] 5.1 `tools/loop/layout.tsv`: `tests/loop-cases.sh` 3813 → 3907 and `tests/cases/driver.sh` 2260 → 2320, each with
      its reason in the row's `note`.
- [x] 5.2 Verify: `driver#noEngineFileExceedsItsBound` passes — `evidence/cases-2.log`.

## 6. The change's own evidence, then the gate

- [x] 6.1 Red on the base: `LOOP_ENGINE` at the base commit's `tools/loop`,
      `driver#everyEngineScriptIsInTheTable` — `FAIL`, `evidence/red-on-head.log`.
- [x] 6.2 Copy the logs into `evidence/`, confirm `tools/feature-list/specs.json` already names the capability
      (`agent-issue-loop`), and run `bash tools/loop/evidence-check.sh <this change> --root .` to `PASS` —
      `evidence/evidence-check.log`.
- [x] 6.3 Archive the change with `openspec archive --yes`, then the gate: `./tools/loop/gate.sh` — `evidence/gate.log`.
