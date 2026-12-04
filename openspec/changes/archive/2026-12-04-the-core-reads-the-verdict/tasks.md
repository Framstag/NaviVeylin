# Tasks — the shape of a report, answered once

- LOOP-ROUTE: guidelines/Backlog.md §7

## 1. The verb

- [x] 1.1 `tools/loop/core/Report.java`: `report --file <f> --role <phase>` → `{bytes, complete, verdict, gate,
  changeAnswered, lastLine}`, the closing line chosen by the phase, the verdict read where it stands (#793), a 0-byte
  file answered `complete:false` (#827).
- [x] 1.2 Declare it in `tools/loop/core/LoopCore.java` (one arm, one usage line) and in
  `tools/loop/core/CaseList.java` (`core#theReportShapeIsOneAnswer`).

## 2. The five readers

- [x] 2.1 `report_verdict`, `last_line`, `answer_complete`, `gate_answered` and `change_answered` in
  `tools/loop/evidence.sh` become one `loop_core report` each. **Their names and signatures stay**, so the sixteen call
  sites in `run.sh` do not move. `answer_complete` keeps its caller's closing-line regex in shell, which is the caller's
  own fact and not the shape's.
- [x] 2.2 Verify: `bash -n tools/loop/evidence.sh` parses; the five names still resolve for every `run.sh` call site
  (`--group run` 203/203 and `--group report` 57/57 are that verification); no reader greps the file for a shape fact
  any more.

## 3. The case

- [x] 3.1 `core#theReportShapeIsOneAnswer`: a 0-byte report is `complete:false`; a fenced `VERDICT: PASS` is `PASS`
  (#793); a report that ends mid-word is `complete:false` (#224); `lastLine` is the child's own last words (#212); an
  unknown phase is a usage refusal.
- [x] 3.2 Register it: the row in `CaseList.java` and the dispatch arm in `tools/loop/tests/loop-case-index.sh`.

## 4. The falsification

- [x] 4.1 Record `952.1` in `tools/loop/tests/loop-mutations.sh`: the newline test dropped, so a report cut mid-word
  reads as an answer.
- [x] 4.2 Verify: `loop-mutations.sh --only 952.1` — `RED` 6.6 s, `green again` 4.2 s; `--check` 499 records apply.

## 5. The suite, then the gate

- [x] 5.1 `--group run` 203/203 (1 637.40 s) and `--group report` 57/57 (86.53 s) — the two groups the five readers are
  reached from; the whole suite is `5.2`.
- [x] 5.2 The gate once over the tree this change leaves.
- [x] 5.3 Nothing unrelated was found to file.
