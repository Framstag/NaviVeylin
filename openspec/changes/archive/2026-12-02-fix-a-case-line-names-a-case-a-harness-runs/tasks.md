# Tasks

LOOP-ROUTE: guidelines/BuildTests.md §6

No task compiles or builds: this change edits three shipped spec files and adds no case, so each task's verification is
the structural check of the file it edits, and the loop's gate owes nothing for a spec-only delta
(`tools/loop/loop.conf:1114`). The whole-checker run is task 5.

## 1. The two lines that leave the class out of the case name

- [x] 1.1 `openspec/specs/auto-smooth-follow/spec.md:257` and `:264`: `auto#theCarOverlayOffsetIsTheFramesShift` →
  `auto: AutoMapRendererDisplayedViewportTest.theCarOverlayOffsetIsTheFramesShift`, the case at
  `auto/src/test/java/com/naviveylin/auto/AutoMapRendererDisplayedViewportTest.kt:26` and the `module: Class.method`
  form the registry's `gradle` row declares for `auto/src/test`.
  — *Verified:* `bash tools/check-case-names.sh` prints no line for `auto-smooth-follow/spec.md`, and
  `./tools/look.sh 'auto: AutoMapRendererDisplayedViewportTest\.' --path openspec/specs/auto-smooth-follow/spec.md`
  counts 2.

## 2. The line that puts a path where the case belongs

- [x] 2.1 `openspec/specs/current-road-info/spec.md:155`: the `**Case**:` line becomes the shipped `none — <reason>`
  form, with the guard's path and line in prose (`app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt:340`).
  — *Verified:* the checker prints no line for `current-road-info/spec.md`, and the path is still on the line.

## 3. The line whose case #1124 deleted

- [x] 3.1 `openspec/specs/agent-issue-loop/spec.md:5301`: `run#doesNotCloseOnAMergeTheBaseCannotTake` →
  `none — <the arm #1124 removed, and the two cases that now measure each half>`.
  — *Verified:* the checker prints no line for that scenario, and the two cases the reason names resolve
  (`bash tools/check-case-names.sh` prints no `unresolved` line for either).

## 4. The line whose case was never added

- [x] 4.1 `openspec/specs/agent-issue-loop/spec.md:7498`: `core#theBudgetDecisionIsOneObject` → `none — <the verb is
  not in the tree, with the command that shows it>`.
  — *Verified:* `git log --all --diff-filter=A -- tools/loop/core/Budget.java` prints nothing and
  `tools/loop/core/CaseList.java` carries no such row; the checker prints no line for the scenario.

## 5. The structural check, in place of a build

- [x] 5.1 `bash tools/check-case-names.sh` exits `0` and prints no `unresolved` line — the verdict on this tree is
  `CASE-NAMES: ok harnesses=41 lines=1697 named=1493 none=110 unnamed=94 unclaimed=6051`, the item's `refused
  unresolved=0` read as the verdict's other form; the checker's own suite
  (`bash tools/tests/check-case-names-selftest.sh`) passes all 12 cases, its refusal arm
  (`traceability#aNameNoHarnessRunsIsRefused`) and its green arm (`traceability#aNameTheLoopSuiteRunsResolves`) with it.
  — *Verified:* `evidence/green-check-case-names.txt` and `evidence/check-case-names-selftest.txt`, beside the
  pre-repair `evidence/red-on-head-case-names.txt` (`refused unresolved=5`) and `evidence/red-case-traceability.txt`.
- [x] 5.2 The gate is run once for the item and its own line quoted, even though a spec-only delta owes no step: its
  verdict is `nothing owed`, which is the profile's statement that this delta's check is 5.1 and not a suite.
