# Tasks — the run's six counts are derived once in the core

Spec: `agent-issue-loop`, added requirement "The run's six counts have one spelling" (delta
`specs/agent-issue-loop/spec.md`). Scope: `tools/loop/**` and `guidelines/Backlog.md`, so the gate owes the loop's
shell suite and this session runs it once.

## 1. The red case, before production code

- [x] 1.1 `tools/loop/tests/cases/report.sh`: add `report#theSixCountsHaveOneSpelling` — a state holding one
  authored closure, one adopted closure, one falsified item, one skip, one block and one cut; it asks the core for
  the six counts and asserts the report, `state.sh report` and `state.sh show` each print the core's numbers.
  Declared in `tools/loop/tests/loop-case-index.sh` (list and arm) with its `# files:` declaration.
  *Verified*: `bash tools/loop/tests/loop-selftest.sh --case report#theSixCountsHaveOneSpelling` fails on HEAD with
  `loop-core: report does not know '--state'` — `tests=1 failures=1` (2026-12-21T23:24:21Z,
  `evidence/red-on-head.xml`).

## 2. The single derivation in the core

- [x] 2.1 `tools/loop/core/Report.java`: add `--state <file>` and `--counts` to the `report` verb; parse the state
  with `Json.parse`, require an `.items` array, and answer one JSON document with the six counts
  (`closed`, `adopted`, `misdiagnosed`, `skipped`, `blocked`, `cut`) rendered through `State.render`.
  *Verified*: `loop_core report --state <fixture> --counts` returns the one document the case expects.

## 3. The shell readers

- [x] 3.1 `tools/loop/report.sh`: replace the six `jq` count derivations at lines 147-158 with one `loop_core
  report --state "$state_file" --counts` call and one `jq` projection into `closed`, `adopted_closed`,
  `misdiagnosed`, `skipped`, `blocked`, `cut`.
  *Verified*: `report#theSixCountsHaveOneSpelling` passes its report assertions.
- [x] 3.2 `tools/loop/state-run.sh` (`cmd_show`) and `tools/loop/state-readers.sh` (`cmd_report`): fetch the core's
  counts document and pass it to the existing `jq` program with `--argjson counts`, printing its six fields
  instead of re-deriving them.
  *Verified*: `report#theSixCountsHaveOneSpelling` passes its state-report and live-show assertions; the existing
  `report#anAdoptedClosureSaysSo` and `report#misdiagnosedIsCountedApart` stay green.
- [x] 3.3 `tools/loop/shared.tsv`: add `report.sh` and `state-run.sh` to the `loop_core` readers row.
  *Verified*: `bash tools/loop/tests/loop-selftest.sh --case driver#theSharedNamesAreDeclared`.
- [x] 3.4 `tools/loop/layout.tsv`: raise the bounds of every engine file the diff grows and record the reason.
  *Verified*: `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound`.

## 4. The owning rule and revert-check

- [x] 4.1 `guidelines/Backlog.md`, "The protocol's one owner is the core": state that the six counts have one derivation in the core and that the
  report and state readers print it, naming `report#theSixCountsHaveOneSpelling`.
  *Verified*: `bash tools/check-doc-routes.sh` and `bash tools/check-rule-routes.sh`.
- [x] 4.2 `tools/loop/tests/loop-mutations.sh`: record the revert-check mutation for the new derivation; run it
  and record the green/red evidence.
  *Verified*: `bash tools/loop/tests/loop-mutations.sh --only '1537.1'` — red 1, not-noticed 0, restore-failures 0.

## 5. Completion before the gate

- [x] 5.1 Complete the change: copy cited XML/log evidence into the change's `evidence/`, run
  `bash tools/loop/evidence-check.sh <change-dir> --root .`, archive with `openspec archive --yes`.
- [x] 5.2 Run the project's gate once via `./tools/loop/gate.sh` and quote its `LOOP-GATE:` line.
