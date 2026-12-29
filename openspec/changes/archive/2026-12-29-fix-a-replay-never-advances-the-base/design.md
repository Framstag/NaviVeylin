# Design — a replay never advances the base past its remote

## Root cause

`cmd_adopt_item` (`tools/loop/worktree.sh`) merged an adoption branch onto the base in the project tree. When the base
was not an ancestor of the branch it ran `gitr cherry-pick $commits`, writing new commits on the base branch without
publishing them; the next run's pre-flight (`tools/loop/run.sh:739`) then refused the base because
`origin/<base>..<base>` was non-empty — a deadlock only a person could break. The same function had no guard against a
branch whose commits carry the `Loop-Interrupted:` trailer of a cut child's `wip:` commit
(`tools/loop/worktree.sh:612`), so a non-answer could be fast-forwarded onto the base.

## The single fix

- Refuse a divergent branch before writing instead of replaying it (`tools/loop/worktree.sh:1046`): `adopt-item`
  exits 5 with `replaying $branch onto the base is refused …`, the branch is left untouched and the existing
  `leftovers.sh:222` refusal arm sets it aside under `loop/leftover/`.
- Refuse any branch whose commits in `base..branch` carry `Loop-Interrupted:` before anything moves
  (`tools/loop/worktree.sh:1010`), naming the trailer.
- Delete `restore_marked_paths` and the cherry-pick block, which no longer have a reachable failure to repair.
- Name the base-ahead state in the report as a land action (`tools/loop/report.sh:1203-1209`):
  `land <base> onto origin/<base> — <n> commit(s) the remote does not have — git -C <root> push origin <base>`,
  parsed from the stop reason the run already records.

## Blast radius

- `tools/loop/worktree.sh` — the wip guard and the replay refusal; `restore_marked_paths` removed.
- `tools/loop/report.sh` — the base-ahead land row in the action list.
- `tools/loop/tests/cases/land.sh`, `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh` — the
  cases and their declarations.
- `tools/loop/tests/loop-mutations.sh` — mutations `1788.1`–`1788.3` replacing `1672.1`.
- `tools/loop/layout.tsv` — raised bounds for `report.sh`, `tests/cases/land.sh` and `tests/cases/run-9.sh`.
- `guidelines/Backlog.recipes.md` section 7d.
- `openspec/changes/fix-a-replay-never-advances-the-base/**`.
- `openspec/specs/agent-issue-loop/spec.md` — removes the orphan duplicate requirement heading that blocked the
  archive rebuild (no requirement body, no scenario).

## Alternatives the evidence eliminated

- **Publish the base after a replay.** No base push exists anywhere in the loop (`#1350` moved base advancement to the
  forge merge), and `worktree#noPushWithoutTheFlag` pins that no base push is taken; adding one would be a second
  mechanism and reverse that rule.
- **Replay only when a publish flag is set.** The default is `push=no`, so the deadlock remains for default runs and
  the pre-screen adopts before any flag reaches `adopt-item`.
- **Keep the cherry-pick and fix only the report.** The run would still create the state its own pre-flight refuses,
  leaving the deadlock in place.
- **Change fast-forward adoption.** Existing cases expect a fast-forward adoption to succeed; the item scopes the
  refusal to the replay path and the cut-child commit.

## Open decisions

none
