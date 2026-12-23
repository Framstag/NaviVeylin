# Tasks — the run's typed record

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate for every task here:
`bash tools/loop/tests/loop-selftest.sh --files tools/loop/…` while iterating, and one full
`bash tools/loop/tests/loop-selftest.sh` before the change is complete (offline: no token, no network, no
device). No Gradle build is owed — no compiled file changes (`guidelines/Build.md` §2, the scope block).

## 1. The vocabulary and the writer

- [ ] 1.1 Write `tools/loop/events.tsv`: one row per kind (`kind<TAB>fields<TAB>format`) for `run-start`,
  `run-end`, `heartbeat`, `item-result` — the four kinds the path is proven with. Fields are `name:type`
  (`text`, `num`, `ident`, `path`) joined by `+`; the format column carries `%s`-style placeholders in field
  order. Verify: `tools/loop/events.tsv` has no row whose field count differs from its format's placeholder count
  (the loader's own refusal, exercised by case 1.4). Satisfies `The event vocabulary is declared`.
- [ ] 1.2 Add `loop_emit` to `tools/loop/lib.sh`: resolve `$LOOP_RUN_EVENTS` beside the state file, load the
  vocabulary once into three associative arrays, escape a `text` field (`"`, `\`, newline, tab), refuse an
  undeclared kind and a missing required field with exit 3 naming kind and field, append one JSON object, then
  render the format to the stream the caller names. Refusal text on stderr, one line. Verify: cases 1.4 and 1.5.
  Satisfies `The run records every fact it prints, once` and `...an undeclared kind is refused`.
- [ ] 1.3 Add the bound: `LOOP_RUN_EVENTS_MAX_BYTES` read through `loop_conf_value` with a default, rotation to
  `<file>.1` with a `record-rotated` row added to the vocabulary, and the rotated name in the event. Verify:
  `run.sh`'s header names the bound it used. Satisfies `The run's record is bounded`.
- [ ] 1.4 Cases `run#anUndeclaredKindStopsTheRun` and `run#aDeclaredKindMissingAFieldStopsTheRun`: drive
  `loop_emit` through a driver stub, assert exit 3, the kind and field on stderr, and no line in the record.
  Each case declares `# files: tools/loop/lib.sh tools/loop/events.tsv`.
- [ ] 1.5 Cases `run#aFullRecordRotatesAndSaysSo`, `run#theRotationKeepsTheOlderFile`,
  `run#theBoundIsARecordedValue`: emit past a small bound, assert `.1` exists, the first event of the new file
  is the rotation, and an unset key falls back to the default named in the header.
- [ ] 1.6 Case `driver#everyEmittedKindHasARow`: grep `loop_emit` call sites across `tools/loop/*.sh` and compare
  both directions against `events.tsv`. Declares `# files: tools/loop/ tools/loop/events.tsv`.
- [ ] 1.7 Cases `driver#noEventCarriesACoordinate` and `run#anEventNamesAnIssueAndAPhaseNeverAPosition`: the
  first refuses a vocabulary row declaring a latitude/longitude-shaped field; the second asserts an item and a
  phase event carry the issue number and the phase name and that an emit handed a coordinate-shaped value is
  refused. Satisfies `No event carries a coordinate` (both surfaces: the vocabulary and the call site).

## 2. The conversion, one phase per task

Each task converts the print-only sites of one phase and updates the `# files:` declaration of every case it
can now reach. The line text each site prints today is preserved verbatim; only its composition moves.

- [ ] 2.1 Header and budget: the run's start, the resolved flags, the armed quota reader. Verify
  `run#aFactPrintedOnceIsRecordedOnce` (new case: drive a run with `--items 0 --minutes 0`, assert one
  `run-start` event per header fact and the same values on the printed line). Declares
  `# files: tools/loop/run.sh tools/loop/events.tsv`.
- [ ] 2.2 The queue and the stop arms: every `stop_run` reason, the pause, the empty queue pass.
- [ ] 2.3 The item: selection, the work package, the result and its reason.
- [ ] 2.4 The child wait: start, `heartbeat`, the bound that fired, the ending status. Verify
  `run#theHeartbeatRecordsTheSecondsItReports` (drive `LOOP_PROGRESS_SECONDS=1` against the stub `pi` and compare
  the event's `elapsed` with the printed number).
- [ ] 2.5 The gate, the review and the tail: the step, the verdict, the round.
- [ ] 2.6 Case `driver#everyPrintOnlySiteIsConverted`: read `tools/loop/*.sh` for lines that print and assert
  each is an `emit` call or a rendering owned by `loop_emit`. Declares `# files: tools/loop/`.

## 3. The report's cross-check

- [ ] 3.1 `report.sh --from-events`: recompute the run-level counts (items, closed, blocked, cut, skipped) from
  the record and print them beside the state's, with a difference line naming both numbers and the item the
  record lacks. Verify cases `report#theRecordAndTheStateAgree` and `report#aDifferenceIsNamedBesideTheFigures`
  (drive one run, then delete one item's events and re-read).
- [ ] 3.2 Case `report#aRunWhoseRecordIsAbsentSaysSo`: remove the record file, assert the report says it is absent
  and claims no agreement. Case `report#theCrossCheckReadsNoChildReport`: a stub `pi` whose answer claims a
  closure the record does not carry — the cross-check follows the record and names the claim unconfirmed.
- [ ] 3.3 `run.sh`'s header names the record's path and states that the state file remains the authority.
  Satisfies `The record and the report's derived figures agree`.

## 4. Documents the code now owns

- [ ] 4.1 `guidelines/Logging.md` §2 gains the rule that an engine's own record is JSON-lines, carries no
  coordinate and is read back rather than grepped. Verify: `tools/check-doc-routes.sh` and the section's own
  route row still resolve (`bash tools/check-doc-routes.sh`).
- [ ] 4.2 `guidelines/Backlog.md` §7 (its section list, via `tools/look.sh '^## ' --path guidelines/Backlog.md`)
  names the run's record beside the state file; `guidelines/BuildEvidence.md` §4f's artifact list gains it.
- [ ] 4.3 `tools/loop/loop.conf` records `LOOP_RUN_EVENTS_MAX_BYTES` with its default and the reason the bound
  exists, in the profile's own prose style.

## 5. Verification

- [ ] 5.1 Full suite green: `bash tools/loop/tests/loop-selftest.sh` — record the case count and the wall time,
  and name any case excluded.
- [ ] 5.2 Revert-check for the undeclared-kind refusal: mutate `loop_emit` to warn instead of exiting
  (`printf … >&2; return 0`), run `--case run#anUndeclaredKindStopsTheRun`, it must fail; restore; re-run green
  forced with `-PforceTests` not applicable here — the shell suite's forced form is
  `bash tools/loop/tests/loop-selftest.sh --case run#anUndeclaredKindStopsTheRun` plus one full run.
- [ ] 5.3 Revert-check for the one-write rule: add one print-only line to `run.sh` (a fact with no emit) and
  `driver#everyPrintOnlySiteIsConverted` must fail; restore, forced green.
- [ ] 5.4 Revert-check for the rotation event: drop the `record-rotated` first line and
  `run#aFullRecordRotatesAndSaysSo` must fail; restore, forced green.
- [ ] 5.5 Revert-check for the difference line: make the cross-check print nothing when the counts differ and
  `report#aDifferenceIsNamedBesideTheFigures` must fail; restore, forced green.
- [ ] 5.6 Revert-check for the coordinate rule: add `lat:num` to a vocabulary row and
  `driver#noEventCarriesACoordinate` must fail; restore, forced green.
- [ ] 5.7 On-device equivalent (no device needed — state it): the record is a text file in the run's state
  directory; the measured claims are the file's size per run and that a rotation is rare. Record both from the
  first two runs after this lands, in the change's evidence directory, as `wc -c` on the record and on the
  transcript.
- [ ] 5.8 File every unrelated defect this work finds with `.pi/skills/create-issue` — nothing is fixed here that
  this change did not start.
