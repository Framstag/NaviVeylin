# The worktree is a named arm, and the entry keeps only the sites it reports

- LOOP-ROUTE: guidelines/Backlog.md §7

## Why

`phases.tsv`'s `worktree` row names the engine file whose body performs the phase, and
`driver#anOwnedFunctionIsInItsOwnersFile` reads that column against the file's own functions. The row named
`worktree.sh`, which is the CLI the phase *calls* (`worktree.sh create --branch …`) and performs none of it, while the
phase's body — and the whole of each item's start, the dirty-tree refusals, the kept patch, the branch the item owns
and the pin the attempt is placed at — stood in the entry: `run.sh:761-769` for the run's tree and
`run.sh:972-1182` for the item's start, after the chain's pre-screen unit lifted that body out of the same file
(issue #1185, the worktree unit of #1164's chain). Those two pointers name the base commit `fb1841cc`; the tree this
change leaves carries the same text in `worktree-arm.sh`.

Two things were false at once, and the gate could see neither: the row was green because `worktree.sh` *does* hold
functions, and the entry carried a body no row could find. The item's start was worse — it left the loop with
`continue` and `break`, and a `break` inside a function body is not the caller's edge: `bash -c 'f(){ break; }; while
true; do f; done'` warns `break: only meaningful in a for-, while- or until-loop` and the loop runs on. So the body
had to become a function whose edges are values, not control flow.

## What changed

- `tools/loop/worktree-arm.sh` — the lifted bodies, functions only, sourced by the entry:
  - `worktree_phase` — the run's tree and branch (`worktree.sh create`, the loop-env source, the
    `worktree-started` event). It leaves `worktree` and `branch` set and exits with the create's own status.
  - `item_start_phase <issue>` — one item's start, ending in the three values the loop's edges stood for:
    `0` the item started, `1` the next candidate is the queue's (was `continue`), `2` the run stops (was `break`).
- `tools/loop/run.sh` — sources the arm, keeps both `progress` sites (`progress worktree`, `progress item`) and the
  entry's own `while` loop, and enters the arm at `worktree_phase` and `item_start_phase "$issue"`, reading the
  status back into `continue`/`break`.
- `tools/loop/layout.tsv` — a row for the arm (bound 320, order 6, `owns` = both functions, `kinds` `-`).
- `tools/loop/phases.tsv` — the `worktree` row's `owner` becomes `worktree-arm.sh`.
- `tools/loop/shared.tsv` — the arm as a reader of the names it reads, `worktree_phase` declared, and `branch`'s
  assigner handed to the arm.
- `tools/loop/tests/loop-mutations.sh` — the six records whose expression named a line that moved (13.10, 13.11,
  24.1, 32.1, 36.1, 100.1) name `worktree-arm.sh`, and two expressions follow the edges they mutate (100.1's
  `continue` is now `return 1`; 1183.2's row pattern names the arm).
- `tools/loop/tests/cases/worktree.sh` — `theWorktreeAndTheItemStartAreTheArmsOwnBody`, red on the base because the
  arm is not there at all, and reading the ten edges against the entry's mapping as well as the row.
- `openspec/changes/fix-the-worktree-is-a-named-arm/specs/agent-issue-loop/spec.md` — the `phases.tsv` requirement
  MODIFIED: a phase whose body leaves the loop hands back the edge as a value, and the site maps it back.

surface: 1 case added, 0 rewritten, 0 fixtures realigned — `tools/look.sh 'phases.tsv' --path tools/loop`.

## Blast radius and rollback

The entry loses 204 lines and gains 13; nothing else in `run.sh` moves. Behaviour is unchanged by construction: the
two functions are the deleted region's own text (verified line for line against the diff), and the only semantic
change is the one the edges needed — `continue`/`break` inside the arm become `return 1`/`return 2`, which the entry
maps back. Rollback is the revert of the seven files; the arm file is new, so no other reader of it exists.
