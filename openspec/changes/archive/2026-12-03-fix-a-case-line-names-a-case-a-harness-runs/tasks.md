# Tasks — #1155, a `**Case**:` line names a case a harness really runs

LOOP-ROUTE: guidelines/BuildTests.md §6

No spec delta (`skip_specs: true`, see `.openspec.yaml`): the requirement this change answers is `change-readiness`'
"A scenario's case name resolves to exactly one harness", and the repair is to the shipped spec lines that requirement
already governs. No compiled file is touched, so no task owes a build; each one's verification is the check itself.

## 1. The red on the base

- [x] 1.1 `bash tools/check-case-names.sh` on `839f49c1` refuses with five unresolved names and exits `1`.
      Verification: `evidence/red-on-head-case-names.txt` — `CASE-NAMES: refused unresolved=5 duplicates=0 rows=0
      undeclared=0 hinges=0`, exit=1, 2026-12-03T05:37Z, the five lines listed with their spec `file:line` and
      scenario.

## 2. The five `**Case**:` lines (`openspec/specs/`)

- [x] 2.1 `auto-smooth-follow/spec.md:257`, `:264`: `auto#theCarOverlayOffsetIsTheFramesShift` →
      `auto: AutoMapRendererDisplayedViewportTest.theCarOverlayOffsetIsTheFramesShift`, the form the same file writes
      on its six other case lines (`:117`). Verification: the green run below reports neither line.
- [x] 2.2 `current-road-info/spec.md:155`: the path in the case position → `none — …` with
      `app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt:340` in prose. Verification: `CASE-NAMES`
      counts the line as `none` rather than `unresolved`, and `none` in the green tally is 102.
- [x] 2.3 `agent-issue-loop/spec.md:5301`, `:7512`: `run#doesNotCloseOnAMergeTheBaseCannotTake` and
      `core#theBudgetDecisionIsOneObject` → `none — …`, each naming what is absent (the case `0e3259a3` removed, the
      verb `tools/loop/core/` does not hold). Verification: the green run reports no `run#` or `core#` refusal.
- [x] 2.4 The whole checker is green on the tree this change leaves. Verification:
      `bash tools/check-case-names.sh` → `CASE-NAMES: ok harnesses=41 lines=1701 named=1505 none=102 unnamed=94
      unclaimed=6042`, exit=0 — `evidence/green-check-case-names.txt`.

## 3. The two prose sites the checker does not read

- [x] 3.1 `guidelines/Backlog.recipes.md:1614` names `worktree#theRefusalNamesThePathsTheRecordCarries` and mutation
      `883.2` instead of the removed case and the mutations `883.4` and `58.2`. Verification:
      `bash tools/loop/tests/loop-selftest.sh --list` prints the case (`evidence/loop-suite-case-list.txt:385`, 613
      names), and `tools/loop/tests/loop-mutations.sh` still carries `883.2` and no `883.4` or `58.2` record.
- [x] 3.2 `tools/loop/worktree.sh:791`: the comment keeps the measurement (`expected '2', got '1'`) and attributes it
      to that case instead of the removed one; its `awk`/`clause` lines are untouched. Verification:
      `bash tools/loop/tests/loop-mutations.sh --check --files tools/loop/worktree.sh` → `selected 24 of 492
      records`, `all 24 cases passed`.

## 4. The gap this change does not close

- [x] 4.1 The merge-refusal scenario keeps `none` and says on the line that the arm carries no case since #1124;
      writing that case is a behavioural gap of the loop suite, named in the report's `NOTE:` rather than covered
      here. Verification: `agent-issue-loop/spec.md`'s `**Case**: none —` line names `0e3259a3` (#1124) and both
      cases that measure the halves.

## 5. The checker's own falsification

- [x] 5.1 `bash tools/tests/check-case-names-selftest.sh` is green on the tree this change leaves. Verification:
      `check-case-names-selftest: all 12 cases passed`, exit=0 — `evidence/check-case-names-selftest.txt`.

## 6. Evidence and the gate

- [x] 6.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-a-case-line-names-a-case-a-harness-runs --root .`
      reports no `FAIL` from the change root, before the gate. Verification: the run's own lines, and the check is
      green before the archive moves the directory.
- [x] 6.2 The change is archived with its evidence (`openspec archive --yes`), so the tree the gate measures and the
      tree a round reads are one.
- [x] 6.3 `./tools/loop/gate.sh` runs once, after the archive. Verification: its `LOOP-GATE:` line, quoted in the
      report.
