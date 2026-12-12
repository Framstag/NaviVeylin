# Tasks — the outcome classifier is a core verb

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## 1. The verb

- [x] 1.1 `tools/loop/core/Classify.java` — the ten classes, the nineteen sites they answer and the sentence each site
      writes, moved from `tools/loop/evidence.sh` byte for byte; the record's twenty-five field names as `--field
      name=value`; `--verdict` prints the class and the reason on two lines and nothing else on stdout; a class the core
      does not carry, a site the class does not know and a field the record does not carry are three refusals with
      status 2 and no verdict.
      Verification: `javac --release 17 -d <tmp> tools/loop/core/*.java` is silent, and
      `bash tools/loop/tests/loop-selftest.sh --case core#theClassifierAnswersEveryClassThatBlocks` passes
      (`evidence/green-classifier.log`).
- [x] 1.2 `tools/loop/core/LoopCore.java` — one dispatch arm (`classify`), one usage line, and `--cases` lists the two
      cases through `tools/loop/core/CaseList.java`.
      Verification: `java -cp <classes> LoopCore --help` names the verb, and the suite's case-list rows are in all three
      sets (`tools/loop/core/CaseList.java`, `tools/loop/tests/loop-case-index.sh`,
      `tools/loop/tests/loop-cases.sh`) — `core#theCoreListsItsOwnCases` passes.

## 2. The entry, unchanged in what it does

- [x] 2.1 `tools/loop/evidence.sh:1015` — `class_core` expands the record (`step_input_*`, the names `step_input_field`
      already answers) into `--field` pairs and prints the core's `--verdict`; the ten `class_<name>` functions become
      one line each that names their class. `step_classify` keeps its refusals, its filling and its `block()` call.
      Verification: the base commit's ten functions and this change's ten entries answer the same two lines for all
      nineteen sites over six variants of the record — 114 answers, 0 differences (`evidence/shell-parity.log`), and
      `step#uncommittedAndRefusedAreFunctionsOfTheRecord` passes (`evidence/green-step.log`).
- [x] 2.2 `tools/loop/tests/cases/step.sh:13` — the case's probe reads the engine's library through `$here` the way
      every other caller does (it built `$here` from a file path, which no shell can resolve), and its `refused
      gate-closed` expectation is the sentence the arm writes, not the label it stopped writing in #1317 — that case is
      red on the base commit for both reasons (`evidence/red-on-base.log`). `core_ensure` is called so the probe runs the
      classes the suite verified.
      Verification: `step#uncommittedAndRefusedAreFunctionsOfTheRecord` passes; its mutation `1318.1` still turns it
      red (`evidence/mutations.log`).
- [x] 2.3 `tools/loop/tests/loop-cases.sh` — two cases: `core#theClassifierAnswersEveryClassThatBlocks` (ten classes, the
      pinned sentences of two records, and the three refusals) and `core#theShellEntryHandsTheRecordOver` (what
      `step_classify` blocks with is what the core answers).
      Verification: both pass (`--group core`, `evidence/green-core-group.log`), and the first fails on the base
      commit with `loop-core: unknown verb 'classify'` (`evidence/red-on-base.log`).

## 3. The tables and the portability proof

- [x] 3.1 `tools/loop/layout.tsv:23` — `class_core` added to `evidence.sh`'s owned names, and the note records the file
      at 1 100 lines (its bound of 1 548 refuses growth only).
      Verification: `driver#anOwnedFunctionIsInItsOwnersFile` and `driver#noEngineFileExceedsItsBound` pass
      (`evidence/green-core-group.log`).
- [x] 3.2 `tools/check-portability.sh:227` — `tools/loop/core/Classify.java` joins the printed exclusion list beside
      `CaseList.java`: the ten class names are the engine's own vocabulary (`tools/loop/block-classes.tsv` declares the
      same ten rows), and one of them is also a status label this project declares.
      Verification: `bash tools/check-portability.sh` is `OK — 81 engines and 9 templates name no project value`, its
      self-test passes 31 cases, and `core#thePortabilityCheckReadsTheCore` passes (`evidence/portability.log`,
      `evidence/portability-selftest.log`).
- [x] 3.3 `tools/loop/block-classes.tsv:1` — the header names the core as the file that answers a site's sentence.
      Verification: `block#theClassifierAnswersEverySiteThatBlocks` passes (`evidence/green-core-group.log`).

## 4. Falsification and the gate

- [x] 4.1 The mutation set that owns `tools/loop/evidence.sh` re-run whole: every record is red-when-mutated and
      restored byte for byte, and the one record whose pattern the move invalidated (`983.1`) is retargeted at the file
      the sentence now lives in and re-proved on its own.
      Verification: `bash tools/loop/tests/loop-mutations.sh --files tools/loop/evidence.sh` and
      `--files tools/loop/core/Classify.java` (`evidence/mutations.log`).
- [ ] 4.2 `./tools/loop/gate.sh`, run once on the completed change.
      Verification: the run's `LOOP-GATE:` line, quoted in the worker's report.
