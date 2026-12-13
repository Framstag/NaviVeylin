# Tasks — a label is a projection of the record

## 1. The record carries the projection

- [x] 1.1 `state.sh` gains `projection <issue> --in-flight yes|no --awaiting none|decision|device`, writing
  `.projection["<issue>"] = {inFlight, awaiting, at}`, with its dispatch arm and its usage line.
  Verify: `bash tools/loop/state.sh projection 21 --in-flight yes --awaiting none` on an initialised state
  writes the key, and a second call for the same issue replaces it rather than adding a row —
  `jq -c '.projection' .pi/loop-state.json` names one entry.

## 2. The projection is read and repaired

- [x] 2.1 `labels.sh` gains `reconcile [--issue N] [--record FILE] [--withdraw-in-flight]`: it computes the
  label set the record implies, reads the item's labels through `loop_issue_json`, and writes only the
  difference through `update.sh`, over the managed set alone.
  Verify: `labels#reconcileWithdrawsAStaleInFlightLabel` and `labels#reconcileRestoresALabelTheRecordRequires`
  pass, and `labels#reconcileLeavesTheOtherLabelsAlone` passes.

- [x] 2.2 The three cases are declared in `loop_shell_cases()`, dispatched in
  `tools/loop/tests/loop-case-index.sh`, and carry their `# files:` first line.
  Verify: `driver#everyCaseDeclaresTheFilesItCanReach` and the suite's own list are green
  (`bash tools/loop/tests/loop-selftest.sh --list | grep labels#reconcile`).

- [x] 2.3 `tools/loop/layout.tsv` carries the new bounds for the files this change grows.
  Verify: `driver#noEngineFileExceedsItsBound` is green.

## 3. The record leads the label

- [x] 3.1 Every `labels.sh` transition writes `.projection` before it writes the label.
  Verify: `labels#verdictToLabelMatrix` stays green, and the gh stub's log for a `needs-decision` transition
  is written after the state file carries `.projection["21"].awaiting == "decision"` — asserted by
  `labels#reconcileRestoresALabelTheRecordRequires`, which reads the projection the transition wrote.

## 4. Run start

- [x] 4.1 `run.sh` reconciles at start from the record it replaced, with `--withdraw-in-flight`, and a
  refusal there does not end the run.
  Verify: `run-1#` the start case is green, and `labels#reconcileWithdrawsAStaleInFlightLabel` drives the
  same verb the run calls.

## 5. The rule, and the surface count

- [x] 5.1 `guidelines/Backlog.md §5` states that a label is a projection of the record, reconciled at start
  and on every transition.
  Verify: `tools/look.sh --section 'Who may write what' --path guidelines/Backlog.md` prints the sentence.

- [x] 5.2 The surface this change moves is counted and recorded.
  Verify: `tools/look.sh 'in_progress|inProgressAgent' --path tools` — 21 matches in 8 files on the base
  commit; this change adds `tools/loop/labels.sh`, `tools/loop/state.sh`, `tools/loop/run.sh`,
  `tools/loop/tests/cases/labels.sh`, `tools/loop/tests/loop-case-index.sh` and `tools/loop/layout.tsv` to
  it: 3 cases added, 0 rewritten, 1 fixture reused (`scenarios/one`, `scenarios/decisions`).

## 6. Evidence

- [x] 6.1 The red run of `labels#reconcileWithdrawsAStaleInFlightLabel` on the base commit, and the green run
  of it and of the two invariants the item names (`labels#neverWritesReservedLabel`,
  `labels#closeRemovesTheDecisionLabel`), are copied into `evidence/`.
  Verify: `bash tools/loop/evidence-check.sh openspec/changes/fix-a-label-is-projected-from-the-record --root .`
