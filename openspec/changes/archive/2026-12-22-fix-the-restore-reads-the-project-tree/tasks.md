# Tasks — the restore reads its paths from the project tree

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7a for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#theRestoreReadsTheProjectTreeNotThePatch`: a probe hands `restore_project_difference` a kept patch naming
      `ops.txt` while the project tree's two readings differ on `round-wrote.txt`, and asserts the reading's path is
      restored and named while the patch-only path is left standing.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#theRestoreReadsTheProjectTreeNotThePatch'` fails on
      the base with `the restore names back the project reading's path alone, not the worktree patch's path: expected
      'LOOP-OUTSIDE-WRITE-RESTORED: round-wrote.txt', got 'LOOP-OUTSIDE-WRITE-RESTORED: ops.txt'` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-22T16:37:21Z`).

## 2. The restore and its declarations

- [x] 2.1 `tools/loop/leftovers.sh` — `restore_project_difference` derives its paths from the `before`/`after`
      project-tree readings through `loop_drop_ignorable_writes`; the kept patch no longer decides what is removed.
      Verify: the new case is green (`evidence/after-change.log`, `evidence/after-change.xml`).
- [x] 2.2 `tools/loop/shared.tsv` — `leftovers.sh` is added as a reader of `loop_drop_ignorable_writes`; the stale
      `project_state_diff` row is removed. Verify: `driver#theSharedNamesAreDeclared` is green.

## 3. Existing case and mutation

- [x] 3.1 `tools/loop/tests/cases/run-3.sh` — realign `run#childWriteOutsideTheWorktreeIsNoted` so a path only the
      kept patch names is left standing and not named as restored; the reading's path is named alone.
      Verify: `run#childWriteOutsideTheWorktreeIsNoted` is green.
- [x] 3.2 `tools/loop/tests/loop-mutations.sh` — record mutation `1495.1`, restoring the patch-deciding path list.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1495.1` red, restore, green —
      `evidence/mutation-1495-1.log`.

## 4. Bounds, docs and evidence

- [x] 4.1 `tools/loop/layout.tsv` — restate the bounds of `run-3.sh` (1185), `run-9.sh` (736) and
      `loop-case-index.sh` (852) with #1495 in each note.
      Verify: `driver#noEngineFileExceedsItsBound` and `driver#theGroupIsCutIntoChunksItCanBeReadIn` are green.
- [x] 4.2 `openspec/specs/agent-issue-loop/spec.md` and `guidelines/Backlog.recipes.md` — state that the restore's
      paths come from the project tree's readings and a patch-only path is left standing.
      Verify: `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`.
- [x] 4.3 `bash tools/loop/evidence-check.sh openspec/changes/archive/2026-12-22-fix-the-restore-reads-the-project-tree --root .` green and
      the change archived with its delta.

The project gate runs once after the archive; its tally is copied to `evidence/gate.log`.
