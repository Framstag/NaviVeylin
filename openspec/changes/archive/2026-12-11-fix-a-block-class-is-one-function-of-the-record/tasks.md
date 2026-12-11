# Tasks — a block class is one function of the step's record

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## 1. The record's three new sources

- [x] 1.1 `tools/loop/evidence.sh:937` — `step_input_read` gains three trailing optional sources (the child, the
      difference the run recorded, the process it could tie to it), each `null` when it carries nothing, and
      `step_input_field` answers them (`:952`).
      Verification: `bash -n tools/loop/evidence.sh` is silent, and `bash tools/loop/tests/loop-selftest.sh --case
      step#theInputRecordCarriesWhatTheArmsRead` passes — the five-source call site is unchanged.

## 2. The class, and its case red first

- [x] 2.1 `tools/loop/tests/cases/block.sh` — the group's one case, declaring `# files: tools/loop/evidence.sh` (`:18`),
      registered in `tools/loop/loop.conf:487` (`LOOP_CASE_FILES`), given its dispatch arm
      (`tools/loop/tests/loop-case-index.sh:771`) and its bound row (`tools/loop/layout.tsv:38`).
      Verification: `bash tools/loop/tests/loop-selftest.sh --case block#outsideWriteIsOneFunctionOfTheRecord` fails on
      the base commit with `class_outside_write: Kommando nicht gefunden` (`evidence/red-on-base.log`).
- [x] 2.2 `tools/loop/evidence.sh:974` — `class_outside_write` returns the class and the reason for the four sites, writes
      no global, and refuses a site it does not know; `tools/loop/events.tsv:44` declares it a composer and
      `tools/loop/layout.tsv:23` records it in the file's owned functions beside the raised bound.
      Verification: the same case passes (`evidence/green-on-change.log`), and
      `bash tools/loop/tests/loop-selftest.sh --group driver` passes 80 of 80 — the table, the composer row and the case
      index are what the driver's own cases read.
- [x] 2.3 `tools/loop/tests/loop-mutations.sh:1825` — mutation `1316.1`, the wording that separates the round-2 tail
      worker's reason from the round-2 worker's.
      Verification: `bash tools/loop/tests/loop-mutations.sh --only 1316.1` prints `RED`, then restores and prints the
      case green again (`evidence/mutation-1316.1.log`, red-when-mutated 1 · not-noticed 0 · restore-failures 0).

## 3. The guideline

- [x] 3.1 `guidelines/Backlog.recipes.md`, the report section — the paragraph stating that a class is one function of
      the record,
      returning the class and the reason and writing no global, beside the list of classes it applies to.
      Verification: `tools/look.sh 'class_<name>' --path guidelines/Backlog.recipes.md` names the paragraph, and
      `tools/look.sh '^## ' --path guidelines/Backlog.recipes.md` still prints the section it sits in as its own.

## 4. Evidence, classification, archive and the gate

- [x] 4.1 The logs above copied into `evidence/`; `bash tools/loop/evidence-check.sh
      openspec/changes/fix-a-block-class-is-one-function-of-the-record --root .` reports no FAIL.
- [x] 4.2 The delta's id is `agent-issue-loop`, which `tools/feature-list/specs.json` already classifies, so this step
      owes it no row (`bash tools/gen-feature-list.sh --check-classification`: unclassified 0).
- [x] 4.3 Archive the change with the delta it merges (`openspec archive --yes`). The gate that follows is the run's
      and measures the tree this change leaves; its tally is the report's `LOOP-GATE` line, not a task here.
