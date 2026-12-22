# Design — structural steps are measured over a trial merge of the moved base

## Root cause

A gate step runs in the item's worktree at its own HEAD (`tools/loop/gate.sh` `start_step`, with the worktree's
uncommitted work), while the request is judged in the tree that merges the item with the base branch's current
commit. A structural check that compares two files — routing figures against the sections they name, the rule-routes
table against the guidelines, an engine file against its recorded bound — can therefore be green on the branch and
red on the request once the base moved.

## The single fix

The profile names the structural commands whose subject is a comparison between files in the new
`LOOP_GATE_MERGED_STEPS` key (`tools/loop/loop.conf`); this project names the doc-routes, rule-routes,
openspec-hygiene, todo-references and case-names checks. When the gate owes one of those commands, `gate.sh`:

1. resolves the base branch's current commit (`resolved base` → `refs/heads/<LOOP_BASE_REF>` when that commit is
   ahead of the resolved base) and prints `LOOP-GATE-MERGE: <command>`;
2. creates one detached worktree at the item's HEAD under the gate's temporary directory (`merged-tree`), applies the
   item's uncommitted tracked diff and copies its untracked files, then runs `git merge --no-commit --no-ff` of the
   base branch's current commit into it;
3. runs the step in that merged copy instead of the item tree, so its own summary, failing cases and tally are the
   merged tree's answer;
4. removes the worktree when the gate ends (`gate_end_on_exit` → `cleanup_merged_tree`), so `git worktree list` never
   keeps a trial tree behind.

A trial merge that cannot be prepared or that conflicts fails the step with `LOOP-GATE-MERGE-FAILED` rather than
falling back to the item tree, because the request cannot be merged as it stands. The trial merge is applied only to
the commands the profile names, never to the build or the suites; one merged copy is shared by all of them.

## Blast radius and rollback

`tools/loop/gate.sh` gains the merged-step branch, the trial-merge helpers and their `layout.tsv` ownership;
`tools/loop/loop.conf` gains the profile key; `tools/loop/layout.tsv` raises the gate and gate-case bounds and adds
the new owned functions; `tools/loop/tests/cases/gate.sh` and `tools/loop/tests/loop-case-index.sh` carry the red
case; `guidelines/Backlog.recipes.md`, section 7c states the rule. Nothing compiled changes, so no build step is owed.
Rollback is the revert of those files; a project that names no commands in `LOOP_GATE_MERGED_STEPS` keeps the old
behaviour.

## Alternatives eliminated

- **Measuring the item tree twice, before and after a base move** — still never measures the merge of the two; the
  pair only exists once both are in one tree, which is the reported evidence (#1416, `check-doc-routes.sh`).
- **Merging in the item worktree** — would dirty or rewrite the tree the round's diff is read from; the throwaway
  worktree keeps the item tree untouched and is discarded with the gate.
- **Applying the trial merge to every step** — the build and the suites are not comparisons between two files, and
  the issue bounds the cost to the seconds-long structural steps.
