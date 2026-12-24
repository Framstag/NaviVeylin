# Gate red attribution — `tools/check-openspec-hygiene.sh`

The gate line this item carries (verbatim, never re-run):

`tests=67 failures=0 errors=1 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 725s, ./gradlew :app:assembleMobileDebug --no-build-cache 15s, tools/check-compose-sandbox-rule.sh 2s, tools/tests/check-compose-sandbox-rule-selftest.sh 0s, bash tools/gen-feature-list.sh --check-classification 13s, tools/check-doc-values.sh 0s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 3s, tools/tests/check-doc-routes-selftest.sh 27s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 1s, tools/check-rule-routes.sh 14s, tools/tests/check-rule-routes-selftest.sh 18s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 0s, tools/check-todo-references.sh 7s, tools/check-openspec-hygiene.sh 3s, tools/tests/check-openspec-hygiene-selftest.sh 3s) — failing: tools/check-openspec-hygiene.sh`

The `errors=1` is the failing step alone — `evidence/tools_check-openspec-hygiene.sh.xml`
carries `tests="0" failures="0" errors="1"`; the gradle steps carry `failures="0" errors="0"`
(`evidence/gradlew_test_-PforceTests_-PjvmTestsOnly_--no-build-cache.xml`,
`evidence/gradlew_:app:assembleMobileDebug_--no-build-cache.xml`, both BUILD SUCCESSFUL).

## The failing output, read from the gate child's own output file

From `/home/tim/projects/NaviVeylin/.pi/issue-loop/items/1326/worker-tail-report-gate-output.txt`, lines 94–100:

    gate: tools/check-openspec-hygiene.sh
    ::error file=openspec/changes/a-device-probe-lets-the-run-work-device-items/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — nothing in the tree says which item this change answers, so a second change for that item is caught only by the archive that makes this one unarchivable; write 'x-issue: <number>', or 'x-issue: none' when no item is owed
    Written before the field was required (created before 2026-11-19), reported rather than refused: openspec/changes/a-case-name-resolves-to-one-harness=2026-11-14, openspec/changes/run-event-stream-is-typed=2026-11-14, openspec/changes/settings-taxonomy-and-surface=2026-11-14, openspec/changes/the-bounds-spend-and-budget-are-typed=2026-11-14, openspec/changes/the-print-sites-are-converted=2026-11-14.
    Every capability spec states its Purpose.
    Shipped spec requirements over the 500-character bound: 287 (baseline 289).
    gate: tools/check-openspec-hygiene.sh — 3s
    LOOP-GATE-BASERED-UNMEASURED:tools/check-openspec-hygiene.sh — no clean tree at e4f1c5bffe34 to measure it in, so its red stays with the item

The one `::error` line is the failure. The five legacy changes on the next line are
"reported rather than refused" (informational, exempted as created before 2026-11-19).
The selftest of the check passed (`all 14 cases passed`), so the check itself is healthy.

## Why this change does not touch the red

- The error names `openspec/changes/a-device-probe-lets-the-run-work-device-items/.openspec.yaml`
  — a **different change's** open delta. This change is `a-result-row-shows-its-type-artwork`.
- This change's `tasks.md` enumerates every file it writes: `SearchResultRowArtworkRasterTest.kt`,
  `SearchRowIconsTest.kt`, `ResultMarkings.kt`, `SearchDialog.kt`, `guidelines/UIPhone.md` §6a,
  its own capability delta and its `evidence/`. None is that path.
- A search for `device-probe` over this change's directory returns no matches: this change
  neither reads nor writes that change.
- `openspec/changes/a-device-probe-lets-the-run-work-device-items/` exists in the project's own
  tree (`/home/tim/projects/NaviVeylin/openspec/changes/`) as well — it is not something this
  item created.

## Red before this work, red after it

- **Before:** this change never wrote that path, so its state at the gate is its state at the
  run's base `e4f1c5bffe3460cf4fd2d5496be80d889f85b83e`; the hygiene error is over a file this
  work leaves exactly as it found it. No clean baseline run exists (the gate child's own note:
  `LOOP-GATE-BASERED-UNMEASURED`), so the proof is the path being outside this change's writes,
  not a second gate run — which this item may not spend.
- **After:** `x-issue` appears nowhere under `openspec/changes/a-device-probe-lets-the-run-work-device-items/`
  (search: no matches), so the step stays red after this work too. Repairing it means editing
  another change's directory — outside this change's scope and refused after the gate.

The affected cases and the red case this change answers for are its own: the green gate tallies
(`failures=0`) over its tests, and `evidence/TEST-SearchResultRowArtworkRasterTest.red-on-head.xml`
(`tests="1" failures="1"`, `2026-12-24T16:20:45.612Z`) for the red on HEAD.

Waived clause: `LOOP-GATE-WAIVED` — suite: `tools/check-openspec-hygiene.sh`.
