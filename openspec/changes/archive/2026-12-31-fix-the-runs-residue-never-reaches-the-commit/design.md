# Design — the run's own residue never reaches the item's commit

## Root cause

One mechanism. `cmd_end_item` and `cmd_commit_interrupted` stage the **whole worktree** — `gitw add -A` at
`tools/loop/worktree.sh:657` and `tools/loop/worktree.sh:603`, plus `gitw add -A -- . ':(exclude)openspec/changes/archive'`
at `tools/loop/worktree.sh:628` — and nothing removes the run's own residue before staging. Every untracked path a child
of that round wrote with a relative path therefore becomes a commit on the item's branch. That is how 39 root paths
reached the tree: 15 scratch dumps in `ac68daadd`, the 23-file root `evidence/` tree in `58893569f`, `16743418b` and
`72db74f11`, and `gate-run.log` in `60fb145d0`.

The run already decides this question, at start: `loop_is_project_residue` (`tools/loop/lib.sh:341`) calls a root
dot-entry or a `LOOP_PROJECT_RESIDUE_PATTERNS` name the run's residue, and `run.sh:900-947` moves each into a quarantine
and reports it. `run#theRunsOwnResidueIsQuarantinedAndTheStartGoesOn` is that rule's case. The reading was never applied
where the tree is added.

## The single fix

1. `quarantine_item_residue`, one function in `tools/loop/worktree.sh`, called by `cmd_end_item` and
   `cmd_commit_interrupted` before they stage. It reads `gitw status --porcelain -uall`, keeps the `?? ` lines, walks
   each path's ancestors for the topmost one `loop_is_project_residue` names, and moves it into
   `$(dirname "$LOOP_STATE_FILE")/quarantine/<UTC>`, printing each path it moved. It is a move, not a delete: the
   quarantine the start uses is where the bytes end up.
2. `LOOP_PROJECT_RESIDUE_PATTERNS` gains `evidence`, `evidence/*` and `gate-run.log` (`tools/loop/loop.conf:1561`), so
   the two shapes that are not dot-entries are residue by name, at start as well as at staging. The ancestor walk is what
   covers `evidence/<anything>`: the topmost match is `evidence` itself.
3. The 39 tracked paths are deleted, and `tools/gate-coverage-allow.txt` loses the 16 exact rows that hid them and the
   `evidence/**` family row, which becomes `openspec/changes/*/evidence/*` — the tree a closure's JUnit copy lives in.
4. `tools/check-gate-coverage.sh:106` skips a path the index holds and the tree does not. Without it the deletion is
   itself red: measured `unnamed=39`, exit 1, on the tree that has the files deleted and the rows removed.

## Blast radius

- `tools/loop/worktree.sh` +27 lines (bound raised to 1 686 with its reason in `tools/loop/layout.tsv`), and the two
  staging paths now run one extra reading each. The quarantine is under `.pi/`, which is gitignored, so it cannot enter
  a commit itself.
- `tools/loop/loop.conf`: one value. Every command that calls `loop_is_project_residue` inherits it — the start's
  quarantine now also moves a root `evidence/` tree or `gate-run.log`, which is the intent.
- `tools/check-gate-coverage.sh`: the tracked count in its tally drops by exactly the number of uncommitted deletions,
  and no case asserts that figure.
- The tracked set is 39 paths smaller. Nothing tracked reads them (the item's own reading, re-verified with
  `./tools/look.sh 'evidence/gate'` and by the archived changes, whose evidence lives inside their own directories).

## Rollback

Revert the one commit: the 39 files return with the allowlist rows that named them, `quarantine_item_residue` and its
two calls go, the three pattern names go, and the census's deletion line goes. No data migrations, no state file change.

## Alternatives the evidence eliminated

- **Keep the 16 exact allowlist rows and delete nothing.** The census is green with them (measured: `unnamed=0`,
  allowlisted=202), so the item's own evidence line no longer holds with them in place. But that is the suppression the
  item names: a root scratch path is then a decision nobody wrote, and the next child's new scratch name is red — which
  is #1816's shape, and the reason this item exists. Eliminated: it keeps the defect and hides it.
- **Re-add `.gitignore` rules for the scratch shapes (`/evidence/`, `/gate-run.log`, `/.s*.txt`, …).** Measured
  elimination, not a preference: `loop_project_dirt` reads `git status --porcelain -uall`, which does not report an
  ignored path, so the start's quarantine would never see the residue and would never name it; and `git ls-files` would
  not list it, so the census could not see it either. Ignoring moves the suppression the item blames from the allowlist
  into `.gitignore`, and makes the residue silent instead of moved. Not done.
- **Refuse the item's end when a residue path is present** (`loop_die`). Rejected: a child's stray relative write would
  then turn a finished item into a lost one, and #1144 measured that refusal shape — `.wp1111.md` stopped 58 rounds and
  about 3.5 h on the night of 2026-11-27. The start's own answer (move it, name it, go on) is the project's recorded
  choice and is reused as it stands.
- **Have the run stage with `git add` on the paths it wrote** instead of `git add -A`. Rejected: the item's branch
  carries its change, its archive, the source-copy removal and the gate record; naming that set is a second declaration
  of what an item is, and it drifts the first time one of them moves.

## Open decisions

None. The change follows the reading that already exists (`loop_is_project_residue`), applies it where the tree is
added, and deletes what nothing reads.
