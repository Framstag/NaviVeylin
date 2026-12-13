# Handover — 2026-12-13 15:12

`main` = `1df36602`, clean, pushed. Suite: state 40/40, driver 80/80, gate 48/48, run 219, 555 mutation records apply.

## Landed today (9)
a54e3b35 #1176 · 8de5bf58 #1174 · 3acf394c #1325 · 3a1c1446 #1324 · 233e378f #1333 · 83938244 #1336 ·
1df36602 #1337 · bef0a405 #1173 · 65d75c7f #1172

## Next: #1177 — the `ff-fix` step (epic #1163, plan's head)
Order the item insists on: **rebase → push → CI**, never gate → rebase → push (a rebase rewrites the commits the gate read).
1. `worktree.sh`: a `rebase-onto-base <issue> <branch>` verb — `git rebase <base>`, then `git push --force-with-lease`; a
   conflicting rebase is `block`ed with the conflicting paths named (`git diff --name-only --diff-filter=U`).
2. `run.sh`: call it immediately before `open_pull_request` (#1174's `pr-open` step) and again on a base-moved event.
3. Case `worktree#aRebasedBranchIsForcePushedWithALease` + a refusal case naming the paths; mutation record.
4. Tables: `layout.tsv` (worktree.sh's own row, main's line counts), `events.tsv` if a new kind, `shared.tsv` regenerated.
5. `--group worktree` + `--group run` + `--group driver` + `--group gate` + portability + hygiene.

## Then
#1178 (the forge merges a green PR; #1307 is a residue, not a gate) · #1179 (watch the new pipeline) ·
#1343 → #1344 (the poller and the scheduler rule, both eligible) · #1323 (shape: the `Loop-Interrupted:` marker).

## Open decisions
#1337 closed today (relaxed). #1307 needs a person's `PUT …/protection` with `Build debug APK (all ABIs)`.
