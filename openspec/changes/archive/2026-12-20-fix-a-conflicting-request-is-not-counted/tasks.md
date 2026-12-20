# Tasks — a conflicting request is not counted against the ceiling

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7b for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aConflictedRequestIsNotCounted`: one `CONFLICTING`, one `UNKNOWN` and one `MERGEABLE` request under
      `LOOP_MAX_IN_FLIGHT=3` count 2 and start item 21; one `CONFLICTING` and one `UNKNOWN` under
      `LOOP_MAX_IN_FLIGHT=1` count the `UNKNOWN` request and stop at the ceiling naming the figure.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aConflictedRequestIsNotCounted'` fails on the base
      with `the tick refused a count below the ceiling: 3 pull requests awaiting a merge, the ceiling is 3
      (LOOP_MAX_IN_FLIGHT) — nothing else starts until one of them lands: expected '0', got '3'` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-20T10:57:51Z`).

## 2. The count and its record

- [x] 2.1 `tools/loop/loop.conf` — `LOOP_OPEN_PRS_CMD` reads `number,mergeable` and counts only requests whose
      `mergeable` is not `CONFLICTING`, leaving `UNKNOWN` counted; document the rule in the adjacent comment.
      Verify: the new case passes — `evidence/after-change.log`, `evidence/after-change.xml`
      (`XML tests=1 failures=0`, `2026-12-20T10:58:30Z`).
- [x] 2.2 `tools/loop/tests/loop-mutations.sh` — record `1494.1` restores the unfiltered `LOOP_OPEN_PRS_CMD` and the
      named case goes red, then green after restore.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1494.1` — `red-when-mutated: 1 · not-noticed: 0 ·
      restore-failures: 0`, `evidence/mutation-1494-1.log`.

## 3. The rule's text and the file bounds

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7b — add the paragraph "**What the in-flight ceiling counts.**"
      stating that `LOOP_MAX_IN_FLIGHT` excludes `CONFLICTING` and keeps `UNKNOWN` counted; the spec delta
      `specs/agent-issue-loop/spec.md` carries the requirement and its two scenarios.
      Verify: `bash tools/loop/evidence-check.sh openspec/changes/fix-a-conflicting-request-is-not-counted --root .`
      passes and the guideline section carries the paragraph.
- [x] 3.2 `tools/loop/layout.tsv` — raise `tests/loop-case-index.sh` from 835 to 836 and `tests/cases/run-9.sh` from
      660 to 687, matching the new line counts of the two files this change grew.
      Verify: `driver#noEngineFileExceedsItsBound` passes (and `driver#everyCaseDeclaresTheFilesItCanReach` passes on
      the new case's declaration).
