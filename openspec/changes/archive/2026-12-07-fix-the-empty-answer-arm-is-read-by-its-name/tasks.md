# Tasks — the empty answer's arm is read against the name its row declares

- LOOP-ROUTE: guidelines/Backlog.md §7a

## 1. The case

- [x] 1.1 `tools/loop/tests/cases/run-8.sh:1117` — `case_run_theEmptyAnswerArmIsTheChildsOwnBody`, and its entry in the
      group's list at `tools/loop/tests/cases/run-8.sh:34`. It reads the row's declaration first — the two names in
      `child.sh` (`tools/loop/child.sh:929`, `tools/loop/child.sh:992`), the two sites in the entry
      (`tools/loop/run.sh:1058`, `tools/loop/run.sh:1061`), the `item` row at order 6 (`tools/loop/phases.tsv:31`),
      `child.sh`'s `owns` cell (`tools/loop/layout.tsv:21`) and the two `shared.tsv` declarations
      (`tools/loop/shared.tsv:47`) — and then enters the run at the arm.
- [x] 1.2 Verify the first line the plan owes a case that declares what it can reach:
      `bash tools/loop/tests/loop-selftest.sh --case 'driver#everyCaseDeclaresTheFilesItCanReach'` green, before any
      longer selection is paid for.

## 2. The declarations the case is read from

- [x] 2.1 `tools/loop/tests/loop-case-index.sh:726` — the case's index entry beside the continuation arm's, because a
      case the index does not carry is a name the suite answers "no such case" to.
- [x] 2.2 `tools/loop/tests/fixtures/pi:150` — the `*retry*` role, and the header line
      (`tools/loop/tests/fixtures/pi:19`) that names it the fifth role: the retry's answer is its own, staged apart from
      the change child's silence, or the case cannot tell the two rounds apart.
- [x] 2.3 Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#theEmptyAnswerArmIsTheChildsOwnBody'` green, and
      the run it stages leaves `worker-prompt-retry.md`, `worker-report-retry.md` and one `worker-answer-retry` step
      (`evidence/case-empty-answer-arm.log`).

## 3. The falsification

- [x] 3.1 `tools/loop/tests/loop-mutations.sh:1777` — `1228.1`, which renames `empty_answer_phase` in `child.sh`:
      the row would name a phase the file no longer defines.
- [x] 3.2 Verify: `bash tools/loop/tests/loop-mutations.sh --only 1228.1` is red on the mutation and green on the
      restore — `red-when-mutated: 1 · not-noticed: 0 · restore-failures: 0` (`evidence/mutation-1228.1.log`). A record
      that stayed green would be a case that reads nothing.

## 4. The spec delta

- [x] 4.1 `specs/agent-issue-loop/spec.md` — the requirement "The engine's phases are declared in a table", MODIFIED
      with the scenario "The run enters at the empty answer's arm, and its row names the two bodies", whose **Case** is
      the case above. The delta carries the requirement whole, as the merge reads it.
- [x] 4.2 `tools/feature-list/specs.json:8` — unchanged: `agent-issue-loop` is the capability's own row (`area:
      build-tooling`, `userVisible: false`, `surfaces: []`) and this change introduces no new id.

## 5. Evidence and the gate

- [x] 5.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-empty-answer-arm-is-read-by-its-name --root .`
      reports no `FAIL` from the change root, before the gate (`evidence/evidence-check.log`).
- [x] 5.2 The change is archived with the evidence it cites (`openspec archive --yes`), so the tree the gate measures
      and the tree a round reads are one.
- [x] 5.3 `./tools/loop/gate.sh` runs once, after the archive, and its `LOOP-GATE:` line is quoted in the report.
