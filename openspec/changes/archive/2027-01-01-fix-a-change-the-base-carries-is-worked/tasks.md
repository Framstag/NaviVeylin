# Tasks — a change the base carries is the plan the item works

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives it eliminates,
`guidelines/BacklogWorkflow.md` §6 for the paragraph the delta rewrites, and `openspec/specs/agent-issue-loop/spec.md`
for the requirement the delta restates.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/worktree.sh` —
      `worktree#aChangeTheBaseCarriesIsUsedAsItStands`: the change is committed on the base, `start-item` succeeds,
      the note says the base carries it, the worktree carries the change, and a marker written into the tree's copy
      never reaches the worktree.
      Verify: with `tools/loop/worktree.sh` restored from the base the case fails with `start-item refused a change
      the base carries, which is the dead end #1873 names` — `evidence/red-case-on-base.log`.
- [x] 1.2 `tools/loop/tests/loop-case-index.sh` — one arm for the case.

## 2. The fix and the cases that read it

- [x] 2.1 `tools/loop/worktree.sh` — `copy_named_change` notes the base-carried plan and returns 0.
      Verify: `LOOP_SLOT=1 bash tools/loop/tests/loop-selftest.sh --case
      'worktree#aChangeTheBaseCarriesIsUsedAsItStands'` passes — `evidence/after-change.log`.
- [x] 2.2 `tools/loop/tests/cases/run-10.sh` — the #1772 case becomes `run#aChangeTheBaseCarriesIsWorkedNotSkipped`
      (the item starts rather than being recorded `settled`), and `…IsNotOverwrittenFromTheTree` writes a marker into
      the tree's copy to prove nothing is written over the base's.
      Verify: both cases pass — `evidence/after-change.log`.
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — record 1772.1 mutates the new guard so the case must notice.
      Verify: `bash tools/loop/tests/loop-mutations.sh --check` applies every record —
      `evidence/mutations-check.log`.

## 3. The bound and the guideline paragraph

- [x] 3.1 `tools/loop/layout.tsv` — the two case files' rows carry their new sizes with the reason beside the number.
      Verify: `LOOP_SLOT=1 bash tools/loop/tests/loop-selftest.sh --case
      'driver#noEngineFileExceedsItsBound'` passes.
- [x] 3.2 `guidelines/BacklogWorkflow.md` §6 — the paragraph states that a change the base carries is the plan the
      worktree was cut from, so the copy-in says so and copies nothing.
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass.
