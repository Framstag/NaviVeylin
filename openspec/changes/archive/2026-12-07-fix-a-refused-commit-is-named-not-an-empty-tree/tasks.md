# Tasks — the refused commit is named, and its tree read as uncommitted

## 1. The status read (`tools/loop/run.sh`)

- [x] 1.1 `end-item`'s exit status is read into `end_item_status` and the last line it printed into `end_item_words`
      (`tools/loop/run.sh:1623`), instead of the `>/dev/null 2>&1 || true` that dropped both. Verification: the case's
      run prints `end-item's commit was refused (status 2): loop: end-item: could not commit the fix` where the base
      commit printed `end-item returned` (`evidence/red-on-head.log`, `evidence/green-on-change.log`).
- [x] 1.2 the run's own step is chosen by that status: `end-item returned — HEAD … (base …)` only at 0, and otherwise
      `end-item's commit was refused (status N): <line> — the tree stands uncommitted at HEAD <head> (base <base>)`.
      Verification: the case asserts that whole shape, and asserts `end-item returned` appears nowhere
      (`run#aRefusedEndItemCommitIsNamedByTheRun`).
- [x] 1.3 `commit_refused` is the flag the outcome block reads; a tree at the base that carries a refused commit is
      blocked with the refusal, its status and the head it left in the note, and the words kept for a tree nothing was
      written to stay with that case only (`tools/loop/run.sh:1865`). Verification: the case reads the item's note out
      of the run's own state and asserts it carries `end-item's commit was refused`.
- [x] 1.4 nothing is discarded and nothing is retried: the work stands staged as `end-item` left it (issue #173), and
      no `--no-verify` path is added. Verification: the case asserts `demo-fix.txt` is still in the worktree's status
      after the arm, and the project's own tree is clean.

## 2. The case and its mutation (`tools/loop/tests/`)

- [x] 2.1 `run#aRefusedEndItemCommitIsNamedByTheRun` is declared in `tools/loop/tests/cases/run-8.sh:35`, its body is
      `tools/loop/tests/cases/run-8.sh:1163`, and its dispatch arm is `tools/loop/tests/loop-case-index.sh:727` — a row
      with no arm is refused by the registration check (issue #929), and the first run of this case met exactly that
      refusal.
- [x] 2.2 the case's project installs its own `pre-commit` hook that exits 1 in the worker stub's action, so both of
      `end-item`'s commits are refused and the stub report still claims a close. Verification: the run reaches
      `end-item` with a staged `demo-fix.txt`, which is the state the case reads back.
- [x] 2.3 mutation `1264.1` (`tools/loop/tests/loop-mutations.sh`) restores the discarded status, and the case must go
      red for the arm's own words. Verification: `bash tools/loop/tests/loop-mutations.sh --only 1264.1` reports
      `RED 1264.1` on `reported success but the tree is still at the base commit — nothing was committed` and
      `restore 1264.1 … green again` (`evidence/revert-check.log`).

## 3. The owning text (`guidelines/Backlog.recipes.md`)

- [x] 3.1 `7b`'s paragraph on what a child the run ends leaves states that the run reads the child's status before it
      commits; it gains the sentence that a status `end-item` returns non-zero is named with the head it left, and the
      tree is read as uncommitted and kept. Verification: read against the paragraph, and the case quotes the words
      the paragraph now promises.

## 4. Evidence

- [x] 4.1 `evidence/red-on-head.log`, `evidence/green-on-change.log` and `evidence/revert-check.log` are the runs, as
      the suite printed them, copied at the moment they were produced.
