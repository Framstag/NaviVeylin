# Proposal — a read-only leftover does not stop the run

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Observed.** The night of 2026-12-02 lost its chain twice to one refusal: `loop: run: could not clean the kept
worktree` (exit 2, so the supervisor called it a usage error and stopped), after `Warnung: Fehler beim Löschen von
…/maps/berlin/map.lib — Keine Berechtigung`.

**The condition holds in the tree.** The repair both refusals share, `discard_kept_worktree`
(`tools/loop/leftovers.sh:489`), asks `git -C "$worktree" reset -q --hard` (`:493`) and
`git -C "$worktree" clean -qfd` (`:494`) to discard what the tree carries, and nothing between
`loop_indent "$leftovers_to_name"` (`:491`) and those verbs changes a mode. `git clean -fd` removes untracked paths
by unlinking their entries, and a directory at `0555` cannot be unlinked *in*, so every entry inside it answers
`Keine Berechtigung` and the verb exits non-zero: `git -C "$worktree" clean -qfd || loop_die "run: could not clean
the kept worktree"` (`:494`), and `loop_die`'s exit 2 is the one wording a supervisor reads as "a person typed
something wrong" — the chain ends instead of the round being retried. The two call sites are the start-time repair
behind `--reset-worktree` (`tools/loop/run.sh:567`) and the mid-run discard of the run's own ended child
(`tools/loop/run.sh:1119`).

**Root cause, in one sentence.** The repair asks git to discard the tree without first restoring the write bit a
case's own scratch cleared on the directory it left behind, and a directory that may not be written cannot be
emptied — so the clean refuses on a leftover no item owns.

**The red test.** `run#resetWorktreeRestoresTheWriteBitItNeeds` (`tools/loop/tests/cases/run-8.sh:774`) builds the
measured shape — a `.tmp/junit*/junit*/maps/berlin` directory at `0555` holding two files (`:784-787`) — and asks the
run for `--reset-worktree` (`:790`). On the base the run prints
`loop: run: could not clean the kept worktree: expected '0', got '2'` and the case fails (`evidence/red-on-head.log`,
the base commit's own `tools/` under `LOOP_ENGINE`). Its assertions are that the run exits 0 (`:791`), that the clean
is not the run's end (`:792`), that the read-only tree is gone (`:793`), that the repair names itself (`:794`) and that
the kept worktree's status is empty (`:795`).

**The owning requirement.** `openspec/specs/agent-issue-loop/spec.md`, "The repair a refusal names repairs the tree it
was refused for" — the requirement that says what `--reset-worktree` leaves behind. **The owning guideline section**
is the one the route names, which already states that the run discards its own tree with these verbs and that dirt the
repair cannot discard stops the run naming it; it did not say that the bit is restored first, and the change adds that
sentence (`guidelines/Backlog.recipes.md:1542`).

**Surface.** `tools/look.sh 'discard_kept_worktree'` names the one function the repair is and its two call sites, so
the repair is one rule with one copy; the case is one more row of `run`'s set, registered in
`tools/loop/tests/cases/run-8.sh` and `tools/loop/tests/loop-case-index.sh`. Two rows of `tools/loop/layout.tsv`
assert the shape of the files this change grows — the row of `leftovers.sh` owns the functions defined in it and the
row of `run-8.sh` records the line bound its group is held to — so both are updated with the code, not after it.

## What the item delivers

`restore_write_bits` beside the repair, handed the caller's own status reading, which sets the write bit on the paths
the repair is about to discard; the two `layout.tsv` rows the grown files are held to; the sentence in the route's
section that says so; and the case above.
