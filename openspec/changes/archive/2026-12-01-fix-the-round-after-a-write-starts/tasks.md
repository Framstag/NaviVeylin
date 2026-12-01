# Tasks — #1125, the round after a write starts

## 1. The case (`tools/loop/tests/cases/run.sh`)

- [x] 1.1 `case_run_theRoundAfterAWriteStarts` at `:3413`: two items of one run, each child archiving a change of its
      own, the first child's stub appending `stray` to `$LOOP_CHILD_ROOT/demo-owned.txt` and the second's writing
      nothing there. Verification: the case's own assertions below.
- [x] 1.2 The four facts the arm decides: two `worker-prompt.md` starts in `$PI_STUB_LOG`, no `project-dirty` on the
      transcript, both items `done` and `closed`, and the first item's record carrying
      `LOOP-OUTSIDE-WRITE-RESTORED:` with `demo-owned.txt` in it. Verification: `evidence/green-on-change.log`.
- [x] 1.3 The tree is read too, not only the record: `git status --porcelain -- demo-owned.txt` is empty on the tree
      the second item was handed. Verification: the same case's last assertion.

## 2. The declaration (`tools/loop/tests/loop-case-index.sh`)

- [x] 2.1 The id in the group's list (`:279`) and in the dispatch (`:904`), which is the suite's one declaration since
      issue #1108. Verification: `./tools/loop/tests/loop-selftest.sh --list | grep -c 'run#theRoundAfterAWriteStarts'`
      is `1`, and `--case 'run#theRoundAfterAWriteStarts'` selects it.
- [x] 2.2 A change that touches no compiled file carries the structural check in place of a build: the file this
      change edits is a shell cases file, so `driver#everyCaseDeclaresTheFilesItCanReach` is the check, and it also
      refuses a case whose first-line `# files:` declaration is wrong. Verification: `evidence/declaration.log`.

## 3. The falsification (`tools/loop/tests/loop-mutations.sh`)

- [x] 3.1 Record `1125.1` at `:131`: the restore call at `tools/loop/child.sh:694` replaced by a no-op, asserting this
      case is what notices. Verification: `evidence/red-on-mutation.log` — `RED 1125.1 run#theRoundAfterAWriteStarts
      … the second item is worked too: expected 'done', got 'blocked'`, then `restore … green again`.
- [x] 3.2 The record lands: the harness refuses a pattern that no longer matches, so a green RED is a failure of the
      harness and not a pass. Verification: the same log's `red-when-mutated: 1 · not-noticed: 0 ·
      restore-failures: 0`.

## 4. Evidence and gate

- [x] 4.1 Copy the XMLs and logs the gate produces into `evidence/` as they are produced.
      Verification: `evidence-check.log` resolves every artifact this change cites.
- [x] 4.2 One `./tools/loop/gate.sh` run, its `LOOP-GATE:` line quoted and not repaired.
