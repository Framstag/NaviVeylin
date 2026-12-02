# Proposal — a case line names a case a harness runs

LOOP-ROUTE: guidelines/BuildTests.md §6

## Why

`main`'s `Offline gates` job fails on `Check case-name traceability` on every push to `main`, and on nothing else in
that job: run `46821729353` has `Build debug APK (all ABIs)` and all three `Loop self-test` legs green and this step
red (issue #1155).

**Root cause.** Five `**Case**:` lines in three shipped specs name a case no declared harness runs: two leave the
class out of a case name, one puts a source path where a name belongs, one cites a case a later change deleted, and
one cites a case that was never added because the change that claimed it was restored from a kept patch as documents
only. The checker is right in all five, and the tree is short in five places — which is why this is five edits to
three files and not one repair.

### The red on HEAD

Taken on the run's base `86901ba434b141001554fdb84db126c0216d49cb`, 2026-12-02T17:56Z, whole output in
`evidence/red-on-head-case-names.txt`:

```
$ bash tools/check-case-names.sh
unresolved: openspec/specs/agent-issue-loop/spec.md:5301  run#doesNotCloseOnAMergeTheBaseCannotTake  (The refusal the record carries is the run's own merge attempt)  — no harness lists this name
unresolved: openspec/specs/agent-issue-loop/spec.md:7498  core#theBudgetDecisionIsOneObject  (Every stop condition and the continue case answer one object)  — no harness lists this name
unresolved: openspec/specs/auto-smooth-follow/spec.md:257  auto#theCarOverlayOffsetIsTheFramesShift  (The marker's draw offset is the blit offset)  — no harness lists this name
unresolved: openspec/specs/auto-smooth-follow/spec.md:264  auto#theCarOverlayOffsetIsTheFramesShift  (A site handed the raw preset reddens the case)  — no harness lists this name
unresolved: openspec/specs/current-road-info/spec.md:155  MapCanvasScreenChromeBand  (Street label hidden during navigation)  — no harness lists this name
CASE-NAMES: refused unresolved=5 duplicates=0 rows=0 undeclared=0 hinges=0
exit=1
```

**Owning requirement.** `openspec/specs/change-readiness/spec.md`, "A shipped case line resolves to a case exactly one
declared harness runs" — its scenario "A name no harness runs is refused" is `traceability#aNameNoHarnessRunsIsRefused`,
and the green side of the same checker is `traceability#aNameTheLoopSuiteRunsResolves`; both pass on HEAD, which is what
makes the five lines the defect and not the checker (evidence/red-case-traceability.txt).

**Owning guideline.** `guidelines/BuildTests.md` §6, "Rule: a scenario names a case that resolves to exactly one
harness" — a `**Case**:` line names a case some declared suite really runs; a case no scenario names is a count.

### The item counted four, and the tree carries five

Issue #1155 lists four lines. The fifth, `agent-issue-loop/spec.md:7498`, is the same mechanism and was already in the
tree when the run measured it: `docs: the two epic changes their items name, restored from their kept patches`
(`075b26b1`, #972/#1120) restored that requirement and its change directory from a patch, and carried no code —
`git log --all --diff-filter=A -- tools/loop/core/Budget.java` names no commit. The item's own verification asks for
`CASE-NAMES: refused unresolved=0`, which five lines cannot deliver with four repairs, so this change repairs the fifth
line under the same rule. The unimplemented `budget` verb behind it is **not** this change's subject and is named as a
note in the run's report.

### The five lines, one at a time

1. `auto-smooth-follow/spec.md:257` and `:264` — `auto#theCarOverlayOffsetIsTheFramesShift` is the case's id, not its
   name: the case is `theCarOverlayOffsetIsTheFramesShift` on `AutoMapRendererDisplayedViewportTest`
   (`auto/src/test/java/com/naviveylin/auto/AutoMapRendererDisplayedViewportTest.kt:26`), and the registry resolves the
   `module: Class.method` form the tree already cites (`auto-speed-zoom/spec.md:229`). Two lines, one repair.
2. `current-road-info/spec.md:155` — the line carries `` `MapCanvasScreenChromeBand.kt:340` `` where the case belongs, so
   the path is read as a name. The guard it points at (`app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt:340`,
   `if (!navState.isNavigating)`) has no case of its own: no test composes that band, and the pill's visibility is
   measured through `FreeDrivingStreetPillComposeTest` composing the pill directly. The line becomes the shipped
   `none — <reason>` form (`tools/check-case-names.sh:30`) with the path in prose.
3. `agent-issue-loop/spec.md:5301` — `run#doesNotCloseOnAMergeTheBaseCannotTake` was deleted with #1124
   (`0e3259a3`), because since #1098 the round takes back the paths it left, so the refusal that case drove no longer
   exists — the mutation records 883.4 and 58.2 were removed with it and say so (`tools/loop/tests/loop-mutations.sh:1505`).
   The refusal is measured where it is decided (`worktree#theRefusalNamesThePathsTheRecordCarries`) and the record's
   reading on the report's side (`report#theRefusedLandingIsReadFromTheRecord`). There is no current name to cite.
4. `agent-issue-loop/spec.md:7498` — `core#theBudgetDecisionIsOneObject` is in no `CaseList.java` and in no suite; the
   verb the case was to exercise (`tools/loop/core/Budget.java`, archived change
   `2026-12-02-fix-the-budget-decision-is-one-object` tasks 1.1–1.2) is not in the tree.

## What changes

Five `**Case**:` lines in three shipped specs; no code, no checker, no registry, no gate profile. Two of them gain the
`none — <reason>` form the tree already ships for a scenario no case can exercise, and the reason names the case that
now measures each half where one does.

## Spec delta: none, and why

`guidelines/BuildTests.md` §6 is unchanged by this repair: the rule already states that a `**Case**:` line names a case
a declared harness runs, and the five lines are brought into line with it. A change-relative delta would restate the
three capabilities' long requirements to no effect, so `.openspec.yaml` sets `skip_specs: true` and the edits land
directly in `openspec/specs/**`.

## Verification

`bash tools/check-case-names.sh` exits `0` and prints `CASE-NAMES: refused unresolved=0`. No compiled path changes, so
the loop's gate owes nothing (`LOOP-MEASURE-CHECK LOOP-GATE: nothing owed`) and the structural check stands in for the
build; the case-name checker's own suite (`bash tools/tests/check-case-names-selftest.sh`) still passes.
