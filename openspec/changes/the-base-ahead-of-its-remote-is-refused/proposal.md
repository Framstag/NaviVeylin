<!-- reconstructed: 2026-12-18 from issue #1463, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A base that carries an unpublished landing is not refused before the first item, so the next reset drops it silently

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

surface: the reading the item's record names — `gh issue view 1463 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-base-ahead-of-its-remote-is-refused`.
