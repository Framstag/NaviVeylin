# Tasks — the item gate's seconds do not raise the child cap

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

Spec: `agent-issue-loop`, the modified requirement "One command starts a budgeted run, with no dialogue"
and "Both clocks a run refuses by hold what one item's gate owes" (delta `specs/agent-issue-loop/spec.md`).
Scope: `tools/loop/**` and the two guideline statements of the child bound; the change compiles no Android
code, so the structural checks stand in for a build alongside the loop's own suite.

## 1. Red case on HEAD

- [x] 1.1 Add the group `child` with `child#TheItemGateDoesNotRaiseTheChildCap` (case body in
  `tools/loop/tests/cases/child.sh`, row in `tools/case-harnesses.json`, dispatch arm in
  `tools/loop/tests/loop-case-index.sh`, file listed in `LOOP_CASE_FILES`), remove the old
  `run#theChildCapIsNeverBelowWhatOneItemsGateOwes` case from `tools/loop/tests/cases/run-1.sh`, and run
  it on HEAD: `bash tools/loop/tests/loop-selftest.sh --case
  'child#TheItemGateDoesNotRaiseTheChildCap'` fails 1 of 1 with `the item gate's 7200 s does not raise
  the child cap above LOOP_CHILD_MAX_SECONDS: expected '2700', got '7200'`; XML
  `tests="1" failures="1" errors="0" timestamp="2026-12-29T18:28:28Z"` retained as
  `evidence/red-on-HEAD.xml`, log as `evidence/red-on-HEAD.log`.

## 2. The cap reads the floor and its role's key only

- [x] 2.1 `tools/loop/child.sh`: `child_cap [role]` returns `LOOP_CHILD_MAX_SECONDS` (default 2700) and,
  for a role, that role's own `LOOP_CHILD_MAX_SECONDS_<ROLE>` through `loop_core bounds`; it never reads
  `LOOP_ITEM_GATE_SECONDS`. Update the comments in `tools/loop/child.sh`, `tools/loop/loop.conf`,
  `guidelines/Backlog.recipes.md` (the owning section) and `guidelines/BacklogTooling.md` to state the rule.
- [x] 2.2 Raise `child.sh`'s row in `tools/loop/layout.tsv` from 1485 to 1487 with the reason, and run
  `driver#noEngineFileExceedsItsBound`: PASS.

## 3. Green and structural checks

- [x] 3.1 Run `bash tools/loop/tests/loop-selftest.sh --case
  'child#TheItemGateDoesNotRaiseTheChildCap'`: PASS (XML `tests="1" failures="0" errors="0"
  timestamp="2026-12-29T18:42:58Z"`, retained as `evidence/green-child.xml`, log as
  `evidence/green-child.log`).
- [x] 3.2 Run the structural checks the delta's paths select: `tools/check-doc-values.sh`,
  `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh` (all green), and
  `tools/check-change-readiness.sh` (its `scenario-without-case` refusal names the two inherited scenarios
  the copied requirement already carried without a `Case:` line, not a scenario this delta writes).
- [x] 3.3 Copy the red and green XMLs into `evidence/` and the item's evidence directory, run
  `bash tools/loop/evidence-check.sh openspec/changes/fix-the-item-gate-does-not-raise-the-child-cap --root .`,
  confirm `tools/feature-list/specs.json` already classifies `agent-issue-loop` (`build-tooling`,
  `userVisible: false`), and archive the change with `openspec archive --yes` before running the gate.
