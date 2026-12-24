<!-- reconstructed: 2026-12-18 from issue #1463, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A base that carries an unpublished landing is not refused before the first item, so the next reset drops it silently

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

- **Observed** ✗: the run's pre-flight reads no comparison between the base and its remote's base branch, so a base carrying a landing the remote never received is worked on as though it were current, and any later `git reset`, `git checkout -B` or tidy-up removes the landing while the tracker still says the work landed.

- **Evidence** ⊨: 2026-12-15, this clone — the run adopted two finished attempts and closed #959 and #965 as landed, citing `2aa4c6e95` (cherry-pick, 15:29:02Z) and `2db10610` (fast-forward, 15:28:53Z); at 15:52:30Z the base was reset to `42170d7a`. `git log --grep='#959'` and `'#965'` on `origin/main` answer nothing, and neither case the two items added is in the tree. The loss was found two days

- **Why the publish is not the missing piece** ⊨: `#1018` already says the run publishes the base it landed on. The window that nothing reads is between the merge and the publish, which is one comparison the engine never takes.

- **The change**: `openspec/changes/the-base-ahead-of-its-remote-is-refused/` — the refusal half of the split item #1441, `LOOP-CHANGE-READY: ok`. The record half is #1464 (`a-landing-the-remote-lacks-is-named`), and this child owns `run.sh`'s pre-flight and the case `run#theBaseAheadOfItsRemoteIsRefused`.
<!-- fingerprint: bc2da7035a650ebe2bb5d3159b7d8574402854ca52b00793a8ba2fc289e7e6a1 -->
<!-- tier: b -->
<!-- change: the-base-ahead-of-its-remote-is-refused -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: 1 case added (`run#theBaseAheadOfItsRemoteIsRefused`), 1 engine guard in `tools/loop/run.sh`, 2 event rows added, 1 mutation record added, 1 index row and dispatcher arm, 3 layout bounds restated, 1 guideline paragraph — `tools/look.sh 'refuse-base-ahead|theBaseAheadOfItsRemoteIsRefused'` (10 matches in 8 files)

## Phase A evidence

- **Root cause.** `tools/loop/run.sh`'s pre-flight reads no comparison between the base branch and its
  remote-tracking base branch (`refs/remotes/origin/<base>`), so a base carrying a landing the remote never
  received is worked on as though it were current; a later `git reset`, `git checkout -B` or tidy-up then drops
  the landing while the tracker still cites it.
- **Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md`;
  `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing".
- **Red test.** `run#theBaseAheadOfItsRemoteIsRefused` fails on base
  `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` with `the refusal of a base whose base is ahead of its remote's base
  branch is refused: expected '5', got '0'` — XML `tests="1" failures="1"` (`2026-12-20T01:03:16Z`),
  `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.
- **After the fix.** `evidence/after-change.log` / `evidence/after-change.xml` (XML `tests="1" failures="0"`,
  `2026-12-20T01:03:32Z`) and the revert-check `evidence/mutation-1463-1.log` (record 1463.1: red when the guard
  is disabled, restored green).
