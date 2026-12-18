<!-- reconstructed: 2026-12-18 from issue #1466, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# Every live change lost its files in four seconds and nothing reported it: the set is ignored, so any tidy-up empties it

## Why

- **Observed** ✗: every **file** under `openspec/changes/*/` was deleted at 16:11:46–16:11:50 on 2026-12-18, across all 42 live change directories — `proposal.md`, `design.md`, `tasks.md`, `.openspec.yaml`, `specs/**/spec.md`, `evidence/` — and the directories were left standing, empty. Nothing reported it.

- **Evidence** ⊨: the directory mtimes read `12-18_16:11:49` and `12-18_16:11:50` for changes written days earlier; `git reflog` holds no entry between 13:22 and 16:23, `git stash list` holds two unrelated stashes, and the run's log holds no line about it. Nine of the emptied directories were husks whose archived twin was complete (`2026-12-18-a-stale-branch-is-a-row`, `2026-12-15-the-factory-meas

- **The exposure is structural** ⊨: `.gitignore:82` ignores `openspec/changes/*/`, so a live change is untracked **and** ignored — invisible to `git status`, untouched by any commit, and removed by any `git clean -fdX`, `find … -delete` or tidy-up over that path. The structural fix is `a-live-change-is-committed-when-it-is-created` (#1393), whose rule is exactly that a change is committed when it 

- **The first symptom was a per-item refusal** ⊨: a run answered `LOOP-CHANGE-READY: refused change-unreadable=design.md` and left the item open, hours after the event and one item at a time. `tools/check-change-readiness.sh --all` would have named every husk in one command, and nothing ran it over the set.

- **The change**: `openspec/changes/a-live-change-cannot-be-emptied-silently/` — `LOOP-CHANGE-READY: ok`, three cases (`change-readiness#aHuskIsNamedAsAHusk`, `change-readiness#theWholeSetIsReadInOneCommand`, `sensors#aHuskIsOneIssue`) and the refusal that says which of the two it found.
<!-- fingerprint: 8f75ded79984d60a4406727997314e719e312a8928f384bc31b49a2a3a990ae2 -->
<!-- tier: b -->
<!-- change: a-live-change-cannot-be-emptied-silently -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1466 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-live-change-cannot-be-emptied-silently`.
