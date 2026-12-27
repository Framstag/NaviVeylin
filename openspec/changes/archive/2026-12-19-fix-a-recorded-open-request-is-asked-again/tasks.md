# Tasks — a recorded-open request is answered again

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/land.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `land#aRequestRecordedOpenIsAskedAgain`: an item whose record carries `landed: request-open` is asked of the
      forge again, records `pr-merged`, closes and releases its branch; a still-pending item counts its passes,
      stops being asked after `LOOP_REQUEST_OPEN_MAX_PASSES`, and is named in the report.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'land#aRequestRecordedOpenIsAskedAgain'` fails on the
      base with `the request-open resume arm could not run` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`
      (`XML tests=1 failures=1`, `2026-12-19T20:53:00Z`).

## 2. The arm, its record and the run wiring

- [x] 2.1 `tools/loop/close-arm.sh` — `resume_request_open_landings` reads `.items[] | select(.landed.state ==
      "request-open")`, calls `forge_merge_landing`, records the outcome through `state.sh landing-result`
      (`pr-merged` or `forge-merge-refused` with the reason), increments the pass count for a pending answer,
      closes and releases the branch on `pr-merged`, and skips a request at or above `LOOP_REQUEST_OPEN_MAX_PASSES`.
      `forge_merge_landing` records its refusal reason in `forge_merge_reason`.
      Verify: the case's arm probe reads the requested items, the recorded state and the close label.
- [x] 2.2 `tools/loop/state-item.sh`, `tools/loop/state.sh` — `done` carries `--landing-branch` into the landing
      record, and `landing-result` updates `.landed`, `.merged` and `.closed` for one item.
      Verify: the case reads `.landed.state == "pr-merged"`, `.merged.sha == "abc123"` and `.landed.passes == 3`.
- [x] 2.3 `tools/loop/run.sh`, `tools/loop/loop.conf`, `tools/loop/report.sh` — call the arm at the boundary and at
      the run's end, declare `LOOP_REQUEST_OPEN_MAX_PASSES` (default 3), and print the `requests waiting:` line
      naming a pending request and saying when it is not asked again.
      Verify: the case's report output names `#22 request #9078` and `not asked again`.
- [x] 2.4 `guidelines/Backlog.recipes.md` section 7d — add the paragraph stating the rule and its guard.
      Verify: `tools/look.sh --section 'Refusals, records and the landing' --path guidelines/Backlog.recipes.md`
      prints the paragraph.

## 3. Evidence and gate

- [x] 3.1 Copy the green case log and XML into `evidence/` (`evidence/after-change.log`, `evidence/after-change.xml`, `XML tests=1 failures=0`, `2026-12-19T21:02:15Z`), record mutation 1507.1 in `tools/loop/tests/loop-mutations.sh` and run it (`evidence/mutation-1507-1.log`).
- [x] 3.2 Run `bash tools/loop/evidence-check.sh <change-dir> --root .` (`evidence/evidence-check.log`), the deterministic checks the gate's plan names (`evidence/structural-checks.log`), and the project gate once.
