# Tasks — The run's report counts a landing the remote never received as landed, so a reset base keeps a closure that cites work it does not hold

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7e for the paragraph that owns the rule.

## 1. The work

- [x] 1.1 The change the item #1464 names is implemented as its body states it: `tools/loop/report.sh` compares each
      landing's recorded `merged.sha` with `refs/remotes/origin/<base>`, names an unpublished landing on the
      `landings:` line and leaves an absent `merged.sha` as a record with no commit.
      Verify: `bash -n tools/loop/report.sh`; the cases below are green after the change.
- [x] 1.2 The cases below are added and red before 1.1.
      Verify: `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml` (XML `tests="1" failures="1"`,
      `2026-12-20T01:24:41Z`); `evidence/after-change.log` and `evidence/after-change.xml` (`tests="2" failures="0"`).

## 2. The cases

- [x] 2.1 `land#anUnpublishedLandingIsNamed` — added to `tools/loop/tests/cases/land.sh` with its dispatcher arm in
      `tools/loop/tests/loop-case-index.sh`: an unpublished landing is named with branch and commit and not counted
      as a landing, and a closure with no landing commit stays `1 records no commit` with no unpublished figure.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'land#anUnpublishedLandingIsNamed'` passes.
- [x] 2.2 `land#aPublishedLandingIsCounted` — added beside it: a landing commit `origin/main` carries stays counted
      as a landing and is not named unpublished.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'land#aPublishedLandingIsCounted'` passes.
- [x] 2.3 Revert-check: one mutation each, the named case fails, restore, forced green.
      Verify: mutation records 1464.1 and 1464.2 in `tools/loop/tests/loop-mutations.sh`,
      `evidence/mutation-1464.log` (red when mutated, restored green, not-noticed 0, restore-failures 0).

## 3. Documents and evidence

- [x] 3.1 The guideline that owns the rule states it: `guidelines/Backlog.recipes.md` section 7e carries the
      paragraph beside the publish-refused rule.
      Verify: `bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`.
- [x] 3.2 `openspec validate a-landing-the-remote-lacks-is-named --strict` passes.
      Verify: `Change 'a-landing-the-remote-lacks-is-named' is valid`.
