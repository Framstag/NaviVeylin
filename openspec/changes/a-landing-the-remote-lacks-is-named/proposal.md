<!-- reconstructed: 2026-12-18 from issue #1464, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The run's report counts a landing the remote never received as landed, so a reset base keeps a closure that cites work it does not hold

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Why

- **Observed** ✗: the run's report counts a closure's landing commit as a landing without comparing it with the base's remote-tracking branch, so `report.sh` printed two landings for work `origin/main` never received.

- **Evidence** ⊨: 2026-12-15, this clone — `tools/loop/report.sh` counted two landings while the tracker read `CLOSED status/fixed-by` for #959 and #965 citing `2aa4c6e95` and `2db10610`; `git log --grep='#959'` and `'#965'` on `origin/main` answer nothing, and neither case the two items added is in the tree. The divergence stood for two days and was found by hand.

- **Why the count is the right place** ⊨: the count is the one line a person reads to decide whether the base is trustworthy, and it is computed from `state.sh`'s recorded `merged.sha` — a fact the record already holds, compared against a ref the pre-flight already reads. Nothing new is measured; one comparison is added where the number is printed.

- **The change**: `openspec/changes/a-landing-the-remote-lacks-is-named/` — the record half of the split item #1441, `LOOP-CHANGE-READY: ok`. The refusal half is #1463 (`the-base-ahead-of-its-remote-is-refused`); this child owns `report.sh` and the cases `land#anUnpublishedLandingIsNamed` and `land#aPublishedLandingIsCounted`.
<!-- fingerprint: b091bd51d024c6c3df90db97d1cdf4862fb7283c9d6222d8c9ab6f7d5bb3e686 -->
<!-- tier: b -->
<!-- change: a-landing-the-remote-lacks-is-named -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: 2 cases added (`land#anUnpublishedLandingIsNamed`, `land#aPublishedLandingIsCounted`), 1 engine comparison in `tools/loop/report.sh`, 2 dispatcher arms, 2 mutation records added, 3 layout bounds restated, 1 guideline paragraph — `tools/look.sh 'anUnpublishedLandingIsNamed|aPublishedLandingIsCounted'` (34 matches in 13 files)

## Phase A evidence

- **Root cause.** The report's landings figure (`tools/loop/report.sh:1136`) read the recorded `merged.sha`
  without comparing it with the base's remote-tracking branch (`refs/remotes/origin/<base>`), so a landing commit
  `origin/main` never received was counted as a landing; the comparison now sits at `tools/loop/report.sh:1124`.
- **Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md`;
  `guidelines/Backlog.recipes.md` section 7e "Leftovers, the report and the queue".
- **Red test.** `land#anUnpublishedLandingIsNamed` fails on base
  `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` with `a landing the remote never received is named as unpublished:
  '1 unpublished' not found in:   landings: 0 of 1 reddened main · 1 records no commit` — XML `tests="1"
  failures="1"` (`2026-12-20T01:24:41Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.
- **After the fix.** `evidence/after-change.log` / `evidence/after-change.xml` (XML `tests="2" failures="0"`,
  `2026-12-20T01:24:55Z`) and the revert-check `evidence/mutation-1464.log` (records 1464.1 and 1464.2: red when the
  comparison or its direction is mutated, restored green, not-noticed 0, restore-failures 0).
- **Recorded decision.** When the state carries no landing commit, there is no unpublished figure and the report
  does not fail: an absent `merged.sha` is a closure the record cannot judge (`land#anUnpublishedLandingIsNamed`
  asserts `1 records no commit` and no unpublished figure for it).
