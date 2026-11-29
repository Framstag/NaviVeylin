# Tasks — the row's read asks for its own set

## 1. The red case, on the base

- [x] 1.1 Add `case_lib_theRowsItemsAreNotOnlyTheNewestPage` and its two dispatch entries to
      `tools/sensors/tests/sensor-cases.sh`: a 402-item stub tracker whose two row-labelled items (`5`, `6`) are its
      oldest, the condition list asserted to return both, the fingerprint lookup asserted to reach `5`, and — under
      `GH_STUB_COUNT_LAG=1` — the refusal asserted to state the **row's** counted set (`the tracker reports 1
      issue(s)`), not the tracker's 401.
      Verify: `bash tools/sensors/tests/sensor-selftest.sh --case 'lib#theRowsItemsAreNotOnlyTheNewestPage'` fails on
      the base (`4ec25c07`) at the refusal assertion, the base naming the tracker's 401 (`evidence/red-on-base.log`).
- [x] 1.2 Copy the red run's log and its tally into `evidence/` as `red-on-base.log` (`evidence/red-on-base.xml`,
      `tests="1" failures="1"`).

## 2. The count and the read

- [x] 2.1 `tools/issues/lib.sh` — `issues_set_count [open|all] [label]` scopes its GraphQL query by
      `labels: [$label]` when a label is given; `issues_set_window [open|all] [label]` passes it through. The two
      one-argument call sites (`issues_issue_list`, `issues_issue_list_whole`) are unchanged.
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh` green, 193 cases.
- [x] 2.2 `tools/sensors/lib.sh` — `sensors_issues_of_row` asks for `issues_set_window all "$label"` and passes the
      same label to the list, keeping `issues_set_covered` and the jq filter as the second guard.
      Verify: 1.1's case passes and the whole engine suite is green.
- [x] 2.3 `guidelines/BacklogTooling.md` §9 — the rule states the row's own set: count the label, scope the read by
      it, refuse a read that fills the window, and keep the label the whole of the row's selection.
      Verify: `bash tools/loop/evidence-check.sh openspec/changes/fix-the-row-read-asks-for-its-own-set --root .`
      resolves the route id.

## 3. Evidence, archive, gate

- [x] 3.1 Run the engine's own suite — `bash tools/sensors/tests/sensor-selftest.sh` — and copy its log and tally into
      `evidence/` as `green-suite.log` and `green-on-change.xml`.
- [x] 3.2 Run mutation `8.39` (`bash tools/sensors/tests/sensor-mutations.sh 8.39`) and record red-under-mutation,
      green-after-restore in `evidence/mutation-8.39.log`.
- [x] 3.3 Run `bash tools/loop/evidence-check.sh <this change's directory> --root .` and fix what it reports
      (`evidence/evidence-check.log`).
- [x] 3.4 `openspec validate fix-the-row-read-asks-for-its-own-set --strict`.
- [x] 3.5 `openspec archive fix-the-row-read-asks-for-its-own-set --yes` this change, with the delta it merges.
- [x] 3.6 No Gradle gate: no compiled file is touched. The gates this change owes are the two shell suites above,
      `tools/check-portability.sh`, and the mutation.

LOOP-ROUTE: guidelines/BacklogTooling.md §9
