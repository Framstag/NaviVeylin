# The leftover patch carries only what the item wrote

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

`keep_leftovers` (`tools/loop/leftovers.sh:270`) writes every untracked path in the worktree into the item's
`leftover-from-killed-run.patch`. The run copies the item's prepared change into the worktree before starting the
worker (`copy_named_change`, `tools/loop/worktree.sh:257`), so those copied-in files are untracked too and land in
the patch although the item did not write them. Measured on the 2026-12-18 continuation, the prompt listed 208 files
the item had not written, all of them the live change set.

- **Root cause** ⊨: `keep_leftovers` enumerates untracked paths with `git ls-files --others --exclude-standard`
  (`tools/loop/leftovers.sh:270`) without excluding the change directory the run itself copied in, which
  `copy_named_change` records as `.changeCopies[<item>].source` (`tools/loop/state-item.sh:61`).
- **Red test** ⊨: `run#thePatchCarriesOnlyWhatTheItemWrote` fails on HEAD — XML `tests="1" failures="1"`
  (`2026-12-21T22:44:04Z`, `evidence/red-on-HEAD.xml`), because the patch carries
  `+++ b/openspec/changes/add-prepared-change/design.md` and its three sibling paths.
- **Owning requirement** ⊨: `openspec/specs/agent-issue-loop/spec.md`, "A child the run ended itself leaves no
  commit".
- **Guideline** ⊨: `guidelines/Backlog.recipes.md` section 7b ("What an item costs, and the bounds on it"), the paragraph
  that states what the leftover patch carries.

## What changes

`keep_leftovers` resolves the item's copied-in change directory from the run's recorded `.changeCopies[<item>].source`
(or the item's `change-copy.json`), skips every path under it while building the patch, and writes a header line
naming that directory and counting the paths it left out. No other behaviour changes: tracked differences and every
other untracked or ignored path are still carried as before, and the patch remains a record beside the unchanged tree.

surface: 1 case added, 1 dispatch arm, 1 mutation added, 1 guideline paragraph, 1 spec requirement added —
`./tools/look.sh 'each untracked file'` prints `LOOK: 10 matches in 10 files` (3 live sites: `tools/loop/leftovers.sh`,
`guidelines/Backlog.recipes.md`, `openspec/specs/agent-issue-loop/spec.md`; the other 7 are archived changes).

## Impact

- `tools/loop/leftovers.sh`
- `guidelines/Backlog.recipes.md` (section 7b)
- `openspec/specs/agent-issue-loop/spec.md` (delta in this change)
- `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`

Additive to the patch format (one new header comment line); rollback is reverting this change's commit.

## Rollback

Revert the commit: `keep_leftovers` copies every untracked path again and the patch has no exclusion header line.
