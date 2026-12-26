# Tasks — the begun-work rank reads the `fix/issue-*` refs once per pass

Reference: `proposal.md` for the evidence and surface, `design.md` for the single fix and the alternative it
eliminated, and the routed section (`guidelines/Backlog.recipes.md`) for the paragraph that owns the queue rank.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/prescreen.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `prescreen#theBegunRankCostsOneReadPerCandidate`: the `six` scenario through `run_prescreen` with
      `GIT_TRACE2_EVENT` set, asserting exactly one `for-each-ref` over `refs/heads/fix/issue-*` and none over
      `refs/heads/fix/issue-N-*`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prescreen#theBegunRankCostsOneReadPerCandidate'`
      fails on the base commit, which has no single pass read (`shared=0`) because each candidate reads the
      namespace itself — `evidence/red-on-HEAD.log`.

## 2. The engine fix and its proof

- [x] 2.1 `tools/loop/prescreen.sh` — read `refs/heads/fix/issue-*` once into `fix_refs` before the item
      block (`:270`); `previous_attempt_branch_of` and `begun_branch_of` filter it by the item prefix instead
      of spawning `git for-each-ref`.
      Verify: `prescreen#theBegunRankCostsOneReadPerCandidate` passes — `evidence/after-change.log`.
- [x] 2.2 Behaviour is unchanged: `prescreen#begunWorkLeadsTheQueue` and `prescreen#anAnsweredBranchIsWorkNotADecision`
      still pass — `evidence/unchanged-cases.log`.

## 3. The record and the structural checks

- [x] 3.1 `guidelines/Backlog.recipes.md` — the rank paragraph names the read-once cost (issue #1578).
- [x] 3.2 `tools/loop/layout.tsv` — raise the `prescreen.sh` and `tests/cases/prescreen.sh` bounds.
- [x] 3.3 `bash tools/check-case-names.sh`, `bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`
      and `bash tools/loop/evidence-check.sh <this change> --root .` — pass over the delta.
