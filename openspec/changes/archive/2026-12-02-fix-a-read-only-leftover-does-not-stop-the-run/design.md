# Design — a read-only leftover does not stop the run

## Root cause

One mechanism: `discard_kept_worktree` (`tools/loop/leftovers.sh:489`) discards what the kept worktree carries with
two git verbs — `reset -q --hard` (`:493`) and `clean -qfd` (`:494`) — and neither is given a writable tree. `clean`
removes an untracked path through its parent directory, so a parent at `0555` makes every entry inside it
unremovable: git answers `Fehler beim Löschen von … Keine Berechtigung` per entry, the verb exits non-zero, and the
`loop_die` attached to it ends the run with exit 2 — the code the supervisor reads as a usage error and does not
retry. The trigger is a case's own scratch, not the item's work: `MapSourceSwitchTest` copies its map fixtures in and
clears their directory's write bit without restoring it, so the leftover arrives in the kept worktree with no item
behind it.

## The single fix

`restore_write_bits` (`tools/loop/leftovers.sh:476`), called once inside the repair (`:492`) before the verbs, sets
the write bit on the paths the repair is about to discard. Its paths are the caller's own reading — the
`git status --porcelain` the repair already indented two lines above (`:491`), stripped of its three-character status
prefix — so the function derives nothing a second time and the two call sites (`tools/loop/run.sh:567` behind
`--reset-worktree`, `tools/loop/run.sh:1119` for the run's own ended child) stay one rule with one copy.
`chmod -R u+w` on an already-writable tree is a no-op and costs milliseconds.

## What is deliberately not changed

- **The `loop_die` line.** `git -C "$worktree" clean -qfd || loop_die "run: could not clean the kept worktree"`
  (`:494`) stays byte-for-byte: it is the anchor mutation `13.5` of `tools/loop/tests/loop-mutations.sh` rewrites to
  prove the case fails when the clean discards nothing, and a second wording of it would be a second rule.
- **What the refusal says.** The item asks a cleaner that cannot remove a path to say which path and why. Git already
  does: the failing run's own output carries `Fehler beim Löschen von .tmp/junit1/junit2/maps/berlin/map.lib: Keine
  Berechtigung` for every entry, on the run's own stderr, before the refusal — so the refusal needs no path list of
  its own and this change adds none.
- **The exit code a supervisor reads as a usage error.** With the bit restored, this shape no longer reaches
  `loop_die`. A dirty tree the repair genuinely cannot discard still ends the run that way, and whether a *usage*
  error is the right word for it is the item's second, independent half — a policy about exit codes that no
  measurement in this item's evidence settles, and that would change every refusal in the engine. It is named in the
  report as a `NOTE:`, not claimed here.
- **The fixture.** `MapSourceSwitchTest` is another repository's test; a trap in its exit path is that repository's
  change. The run's repair is the side that must survive a case that leaves a mode behind, and it also covers a
  scratch tree from any later case.

## Blast radius

One function added and one call line added in `tools/loop/leftovers.sh`; two rows of `tools/loop/layout.tsv` — the
`leftovers.sh` row owns the new function, and the `tests/cases/run-8.sh` row carries the line bound its group is held
to, raised for the case this change adds (`tools/loop/tests/cases/run-8.sh:774`); one sentence in the route's own
section (`guidelines/Backlog.recipes.md:1542`); the case and its registration in
`tools/loop/tests/loop-case-index.sh`. The
repair runs on every start that finds a dirty kept worktree and on every mid-run discard of an ended child, so the
only behaviour that moves is a tree that git could not clean: it is cleaned instead of ending the run.

## Alternatives the evidence eliminated

- **`git clean -x`.** It would reach ignored paths too, which the repair deliberately does not discard — a kept
  worktree is kept for the sources the *next* run regenerates, and this item's leftover is untracked, not ignored:
  `git status` prints it, which is why the repair was asked for at all.
- **A retry after a failed clean.** The first clean half-removes the tree, and the mutation that proves the case
  guards the clean (`13.5`) replaces the one `clean -qfd` line: a second clean line would keep the mutation from
  disabling the behaviour it mutates.
- **Reading the paths from git's own `clean -nd` output.** That output is localised — this host answers `Warnung:
  Fehler beim Löschen …` — so a parse of it is a parse of a message, not of a tree. The caller's `--porcelain` reading
  is stable and already in hand.

## Rollback

Revert the two hunks in `tools/loop/leftovers.sh` and the case with them; nothing else in the engine reads
`restore_write_bits`, and no spec other than the modified requirement names the behaviour.
