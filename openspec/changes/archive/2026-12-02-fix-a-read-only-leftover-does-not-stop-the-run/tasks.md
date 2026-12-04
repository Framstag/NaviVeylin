# Tasks — a read-only leftover does not stop the run

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## 1. The repair

- [x] 1.1 `restore_write_bits` in `tools/loop/leftovers.sh` beside `discard_kept_worktree`: it reads the caller's own
      `git status --porcelain` reading (`"${1:-}"`), strips the three-character status prefix, and sets the write bit
      with `chmod -R u+w` on each named path, answering 0 whatever the mode was.
- [x] 1.2 `discard_kept_worktree` calls it once, after `loop_indent "$leftovers_to_name"` and before `reset --hard` and
      `clean -qfd`, so both call sites (`tools/loop/run.sh:570`, `tools/loop/run.sh:1122`) get it from the one copy.
- [x] 1.3 Verify: `bash -n tools/loop/leftovers.sh` passes, and
      `tools/look.sh 'restore_write_bits' --path tools/loop/leftovers.sh` names the function and its one call site.
- [x] 1.4 Verify the mutation that guards the clean still applies:
      `bash tools/loop/tests/loop-mutations.sh --check` — mutation `13.5` rewrites the one `clean -qfd` line, which
      this change does not reword.
- [x] 1.5 Both `layout.tsv` rows the grown files are held to: `restore_write_bits` added to the `leftovers.sh` row's
      owners, and the `run-8.sh` row's note records the case this change adds, inside the line bound it already
      carries. Verify:
      `bash tools/loop/tests/loop-selftest.sh --case driver#anOwnedFunctionIsInItsOwnersFile` and
      `--case driver#noEngineFileExceedsItsBound` — each `PASS`, and `driver#theSharedNamesAreDeclared`,
      `driver#theSourceOrderIsDeclared`, `driver#aKindIsEmittedOnlyByItsOwner` still `PASS`.

## 2. The case, red first

- [x] 2.1 `run#resetWorktreeRestoresTheWriteBitItNeeds` in `tools/loop/tests/cases/run-8.sh`: a run of one item, then
      `.tmp/junit1/junit2/maps/berlin` created at `0555` holding two entries, then
      `run_loop … --reset-worktree`; the assertions are exit 0, no `could not clean the kept worktree`, `.tmp` gone,
      `reset-worktree` printed, and an empty `git status --porcelain` in the kept worktree.
- [x] 2.2 Register it in `loop_shell_cases` and add its dispatch row to `tools/loop/tests/loop-case-index.sh`.
- [x] 2.3 The declaration it carries passes:
      `bash tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach` — `PASS`.
- [x] 2.4 Red on the base: `LOOP_ENGINE=<the base commit's tools/loop> bash tools/loop/tests/loop-selftest.sh --case
      run#resetWorktreeRestoresTheWriteBitItNeeds` — `FAIL`, the run printing `run: could not clean the kept
      worktree` (`evidence/red-on-head.log`).
- [x] 2.5 Green in this tree: the same call without `LOOP_ENGINE` — `PASS` (`evidence/cases-1.log`).

## 3. The rule's own prose

- [x] 3.1 The route's section states the sentence this diff owes: the verbs the run discards its own tree with restore
      the write bit on the paths they discard before git is asked to remove them, and a directory a case's scratch
      left at `0555` would otherwise refuse the clean on a leftover no item owns
      (`guidelines/Backlog.recipes.md:1543`).
- [x] 3.2 Verify: `tools/look.sh 'Those verbs restore' --path guidelines/Backlog.recipes.md` names the sentence, and
      `bash tools/check-doc-routes.sh` still resolves every route in the tree.

## 4. The change's own evidence, then the gate

- [x] 4.1 Copy the logs into `evidence/`, and run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-a-read-only-leftover-does-not-stop-the-run --root .` —
      fix what it reports (`evidence/evidence-check.log`).
- [x] 4.2 Confirm the delta needs no classification row: the requirement it modifies is one the capability spec the
      change merges into already names, so `bash tools/gen-feature-list.sh --check-classification` answers as it did
      before the delta.
- [x] 4.3 Archive the change with the delta it merges (`openspec archive --yes`), then run the gate **once**:
      `./tools/loop/gate.sh` — the tree it measures is the tree this change left.
