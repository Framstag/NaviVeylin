# Proposal — a rebase marks the branch's gate evidence stale, and the landing does not read the old verdict

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Observed.** After a boundary rebase rewrites a standing request's commits, the branch's archived change still
carries the `evidence/` a gate read before the rebase, and `carried_verification` accepts it as green although the
commits were rewritten — the gate validated a tree the base never receives (issue #1482).

**Evidence.** Decision 2 of #1459 records that a rebase invalidates the gate evidence and CI on the new head is the
validation the repair owes; `tools/loop/leftovers.sh:669-671` states the same rule for the existing
`open_pull_request` rebase.

**Mechanism.** `tools/loop/worktree.sh:603-615` (`carried_verification`) accepts `openspec/changes/archive/<change>/evidence`
on the branch as green, and `tools/loop/worktree.sh:624-635` (`carried_gate_red`) reads the red verdict from the same
directory; neither reads whether the branch was rebased since the evidence was written. `tools/loop/worktree.sh:1314`
(`rebase-onto`) rewrites the branch's commits without recording that the evidence beside them is stale.

**Red test.** `run#aRebaseMarksTheGateEvidenceStale` in `tools/loop/tests/cases/run-9.sh` fails on the base with
`the rebase wrote no record on the branch` — XML `tests=1 failures=1` (`2026-12-19T00:31:34Z`),
`evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. Transcribed from the runner's summary; the shell suite writes
no JUnit XML.

**Owning capability.** `agent-issue-loop` — the requirement "A rebase marks the branch's gate evidence stale", whose
scenario names `run#aRebaseMarksTheGateEvidenceStale`.

**Owning guideline section.** `guidelines/Backlog.recipes.md` section 7d, the paragraph that states what evidence a
branch must carry to be adopted.

surface: one engine helper pair and one call in `worktree.sh`, one guideline paragraph, one spec requirement with its
case, one case body plus its row and arm, four layout rows, one mutation record and its evidence —
`./tools/look.sh 'carried_verification|carried_gate_red|rebase-onto' --path tools/loop` printed 28 matches in 5 files
(`tools/loop/layout.tsv`, `tools/loop/worktree.sh`, `tools/loop/leftovers.sh`,
`tools/loop/tests/cases/worktree.sh`, `tools/loop/tests/cases/run-9.sh`);
the rule's holders are `tools/loop/worktree.sh`, `tools/loop/leftovers.sh`, `guidelines/Backlog.recipes.md`,
`openspec/specs/agent-issue-loop/spec.md`, `tools/loop/tests/cases/run-9.sh`,
`tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/cases/worktree.sh`, `tools/loop/tests/loop-mutations.sh` and
`tools/loop/layout.tsv`.

## Impact

- Rebased branches gain `evidence/gate-evidence-stale.md` inside their archived change, committed on the branch and
  naming the evidence the rebase invalidated; the landing and `branch-state` read no verdict from that evidence.
- No compiled file changes and no state or tracker migration is involved. CI on the new head validates the rebased
  branch, so the worker runs no second gate.
- Rollback is reverting the `worktree.sh`, guideline, layout and test hunks.
