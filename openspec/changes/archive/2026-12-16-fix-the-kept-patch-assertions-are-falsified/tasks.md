# Tasks

## 1. The two records

- [x] 1.1 `tools/loop/tests/loop-mutations.sh`: the record `1141.1` — `tools/loop/leftovers.sh:298`, the untracked-path
      walk, replaced by `: # the mutation copies no untracked path into the patch`, described as the arm that carries
      `+++ b/<path>`.
      Verify: `./tools/loop/tests/loop-mutations.sh --check` → `all 564 cases passed`; `--only 1141.1` → `RED` with the
      case log line `and the patch carries the path the round wrote: '+++ b/demo-owned.txt' not found in: diff --git
      a/caller/demo-theirs.txt b/caller/demo-theirs.txt`, then `restore 1141.1 … green again`.
      Evidence: `evidence/check-before.log`, `evidence/mutation-1141.1.log`.
- [x] 1.2 `tools/loop/tests/loop-mutations.sh`: the record `1141.2` — `tools/loop/tests/cases/run-3.sh:841`, the copy of
      `HEAD` the patch is applied against, replaced by `cp -a "$p/." "$start_tree/"`, described as the tree the arm is
      checked against.
      Verify: `--only 1141.2` → `RED` for `run#childWriteOutsideTheWorktreeIsNoted`, and the same mutation taken by
      hand reddens the case at `:842` — `Fehler: caller/demo-theirs.txt: Datei oder Verzeichnis nicht gefunden` /
      `the kept patch applies to the tree the run started on` — with the case green once the line is put back.
      Evidence: `evidence/mutation-1141.2.log`, `evidence/manual-red-1141.2.log`.

## 2. The change's own evidence

- [x] 2.1 Copy the two logs the Why and the tasks quote into `evidence/`, and run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-kept-patch-assertions-are-falsified --root .`
      from the change root.
      Verify: the checker prints no `FAIL` line.

## 3. The gate

The gate is the run's own step and is not a task of this change: `./tools/loop/gate.sh` is started detached from the
change root after this archive, and its `LOOP-GATE:` line is copied into the worker's report rather than back into
this file, because nothing outside `evidence/` is written after the gate runs.
