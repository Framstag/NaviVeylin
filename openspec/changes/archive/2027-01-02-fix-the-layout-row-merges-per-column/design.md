# Design — the rebase merges a declaration row by each column's rule

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

Two defects on the same path of `resolve_declaration_conflicts` (`tools/loop/worktree.sh:1503`):

1. The `tools/loop/layout.tsv` arm fills `m[$1]` from the base's bound and prints the branch's row, raising field 2
   only (`tools/loop/worktree.sh:1509-1544`). Field 5 (`owns`) comes whole from the branch, so a base that added a
   name to a row's cell loses it when the branch's row predates the addition.
2. Every arm writes its fixed rows to `"$f"`, a path relative to the project tree the caller stands in, while
   `gitw add` stages the worktree's file (`gitw` is `git -C "$worktree"`). The worktree keeps its conflict markers
   and they are committed, so the merge never reaches the replayed tree.

## The single fix

The layout arm is rewritten as a per-column merge over the two index stages, and each arm writes to the worktree it
stages:

- base rows (`:2`) establish the bound as a number and the `owns` cell as a name set;
- the branch's rows (`:3`) are emitted, with the bound raised to the larger side and the `owns` cell set to the
  union of both sides' names, sorted with a plain comparison and deduplicated;
- a name claimed by one file that a later row claims too sets a bad flag and the `awk` exits non-zero, which is the
  arm's refusal: the resolver returns 1, the rebase is aborted, and the branch is left as it stood;
- every `cat`/`grep` write in the function targets `"$worktree/$f"`, so the fixed rows are what `gitw add` stages.

The `tools/loop/layout.tsv` row for `worktree.sh` is raised to 1 730 with its reason, the new length.

## Blast radius and rollback

Only `tools/loop/worktree.sh`, its `tools/loop/layout.tsv` bound, the one case in
`tools/loop/tests/cases/worktree.sh` and the `guidelines/Backlog.recipes.md` section 7d paragraph change. No
compiled code, no Android module, no capability beyond `agent-issue-loop`. Rollback is reverting `worktree.sh` and
the bound row; the case then fails again exactly as it does on the base.

## Alternatives eliminated

- **Keeping the branch's cell and appending the base's names after it (unsorted).** The driver reads the cell as a
  name set through `layout_owned_refusals`, but `driver`'s bound case and `tools/loop/gen-layout-table.sh` compare
  the table's text, and a table regenerated afterwards would not be byte-identical; the union is sorted and
  deduplicated so the replayed table is the table the generator writes.
- **Raising the bound in a separate commit before the conflict.** The conflict is git's; the resolution is the only
  place that sees both stages, so the merge has to be per column there.
- **Leaving the shared/specs arms writing to the project tree.** They are the same function and the same caller; a
  fix that corrected only the layout arm would leave the other two staging markers, so all four write sites name the
  worktree.
