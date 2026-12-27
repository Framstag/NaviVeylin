# Tasks — a pre-gate round is not ended by its checks

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7b for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aPreGateRoundIsNotEndedByItsChecks`: a pre-gate round records 41 checks under the shipped
      `LOOP_CHILD_CHECKS_MAX=40`, its `VERDICT: PASS` reaches the gate child, the header names
      `child-check-bounds=…reviewer-pre-gate:0`, and the item is not `cut`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aPreGateRoundIsNotEndedByItsChecks'` fails on the
      base with no `reviewer-pre-gate:0` in the header and the item `cut` at the check bound —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-20T03:46:51Z`).

## 2. The per-role check bound

- [x] 2.1 `tools/loop/child.sh` — `child_checks_bound <role>` reads the role's
      `LOOP_CHILD_CHECKS_MAX_<ROLE>` key through `loop_core bounds` with the shared `LOOP_CHILD_CHECKS_MAX` as its
      fallback, `run_child` passes its role and the `LOOP-TIMEOUT` line names the key that fired.
      Verify: `bash -n tools/loop/child.sh`, and `run#childPastItsCheckBoundIsCut` still ends a worker at the shared
      bound while recording `LOOP_CHILD_CHECKS_MAX`.
- [x] 2.2 `tools/loop/loop.conf` — record `LOOP_CHILD_CHECKS_MAX_REVIEWER_PRE_GATE=0` with its measurement note,
      beside `LOOP_CHILD_CHECKS_MAX`.
      Verify: `tools/look.sh 'LOOP_CHILD_CHECKS_MAX_REVIEWER_PRE_GATE' --path tools/loop/loop.conf` names the key.
- [x] 2.3 `tools/loop/run.sh` and `tools/loop/events.tsv` — print `child-check-bounds=` naming every role's
      effective bound in `agent-roles=` order, keep `child-checks-max=` naming the shared value.
      Verify: `run#aPreGateRoundIsNotEndedByItsChecks` reads the header token and the existing
      `run#childPastItsCheckBoundIsCut` still reads `child-checks-max=2`.

## 3. The falsification, record and prose

- [x] 3.1 `tools/loop/tests/loop-mutations.sh` — add mutation `990.1` on `child.sh` that drops the per-role branch
      so the shared bound applies again, with `run#aPreGateRoundIsNotEndedByItsChecks` as its guard.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 990.1` reports the case RED, restores, and reports it green
      again — `evidence/mutation-990-1.log`.
- [x] 3.2 `guidelines/Backlog.recipes.md` section 7b — one paragraph recording the per-role check bound, the
      `LOOP_CHILD_CHECKS_MAX_<ROLE>` key, the pre-gate round's `0`, the header token and guard
      `run#aPreGateRoundIsNotEndedByItsChecks` with mutation `990.1`.
      Verify: `tools/look.sh '990' --path guidelines/Backlog.recipes.md` names the paragraph.

## 4. The structural checks this delta owes

- [x] 4.1 Run every structural check `tools/loop/gate.sh --plan --base 220f852b7f8ea8d55a06ba5c840f15f0edeb7872`
      selects for this delta — `bash -n` on the edited engine scripts, `tools/check-doc-routes.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-rule-routes.sh`, `tools/check-todo-references.sh`,
      `tools/check-case-names.sh`, and the bound case `driver#noEngineFileExceedsItsBound` — and repair every
      refusal before the gate.
- [x] 4.2 Complete the change: copy the XMLs the tasks cite into `evidence/` and the item directory, run
      `bash tools/loop/evidence-check.sh <change dir> --root .`, archive the change with the delta it merges, and run
      the project's gate once.
