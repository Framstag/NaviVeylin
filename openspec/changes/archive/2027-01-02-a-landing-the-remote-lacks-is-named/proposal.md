<!-- reconstructed: 2026-12-18 from issue #1464, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The run's report counts a landing the remote never received as landed, so a reset base keeps a closure that cites work it does not hold

## Why

- **Observed** ✗: the run's report counts a closure's landing commit as a landing without comparing it with the base's remote-tracking branch, so `report.sh` printed two landings for work `origin/main` never received.

- **Evidence** ⊨: 2026-12-15, this clone — `tools/loop/report.sh` counted two landings while the tracker read `CLOSED status/fixed-by` for #959 and #965 citing `2aa4c6e95` and `2db10610`; `git log --grep='#959'` and `'#965'` on `origin/main` answer nothing, and neither case the two items added is in the tree. The divergence stood for two days and was found by hand.

- **Red test** ⊨: `land#anUnpublishedLandingIsNamed` fails on HEAD — XML `tests="1" failures="1"` (2026-12-20T01:24:41Z, base `220f852b`, `evidence/red-on-HEAD.xml`); green after the fix — `tests="2" failures="0"` for `land#anUnpublishedLandingIsNamed` and `land#aPublishedLandingIsCounted` (`evidence/after-change.xml`). The revert-check is `tools/loop/tests/loop-mutations.sh` 1464.1/1464.2 (`evidence/mutation-1464.log`).

- **Why the count is the right place** ⊨: the count is the one line a person reads to decide whether the base is trustworthy, and it is computed from `state.sh`'s recorded `merged.sha` — a fact the record already holds, compared against a ref the pre-flight already reads. Nothing new is measured; one comparison is added where the number is printed.

- **The change**: `openspec/changes/a-landing-the-remote-lacks-is-named/` — the record half of the split item #1441, `LOOP-CHANGE-READY: ok`. The refusal half is #1463 (`the-base-ahead-of-its-remote-is-refused`); this child owns `report.sh` and the cases `land#anUnpublishedLandingIsNamed` and `land#aPublishedLandingIsCounted`.
<!-- fingerprint: b091bd51d024c6c3df90db97d1cdf4862fb7283c9d6222d8c9ab6f7d5bb3e686 -->
<!-- tier: b -->
<!-- change: a-landing-the-remote-lacks-is-named -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1464 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-landing-the-remote-lacks-is-named`.
