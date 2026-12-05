# Design — the item's worker becomes `child.sh`'s `worker_phase`

- LOOP-ROUTE: guidelines/Backlog.md §7a

## The root cause

`phases.tsv:29` names `child.sh` as the owner of the `item` row at order 4, and the entry (`run.sh`) carried the body
that performs it at `run.sh:980-1044` of the base `171952ea`. The row's claim and the tree's shape therefore
contradicted each other, and neither of the two cases that read the column could tell: a row is refused only when its
owner holds no function at all, and `child.sh` holds several. The entry, meanwhile, carried forty statements of a
phase body beside the `progress item` site that reports it.

The chain this change closes had already lifted the same contradiction out of two other sites — the pre-screen
(#1183) and the worktree, and each item's start (#1185) — and each lift was one function in the file its row already
named. This is the third, and the same shape applies: the arm is the deleted region's own text.

## The single fix

`worker_phase` in `tools/loop/child.sh` (`child.sh:769`), entered from the entry's single call at `run.sh:983`, with
`progress item` at `run.sh:979` kept where it stood. The arm:

- names the item's own two files: `events_file` (removed first, so a run that restarts an item inherits no previous
  attempt's spend) and `item_ledger`;
- renders the work package through `issues_core WorkPackage`, with `fingerprint` computed from the item's body and
  `change_readiness_of` called on the copy in the worktree when the item names a change;
- renders `worker-reference.md` and `worker-prompt.md` through `render_prompt` with the same placeholder pairs, and
  refuses a prompt that kept a placeholder through `worker_prompt_bound_check`;
- starts the child through `run_child`, keeps its status in `worker_exit`, and records it as
  `loop_state step A --name worker`.

It emits no `progress` site and takes no edge of the entry's. Everything it assigns, it leaves set, because bash
functions assign in the caller's shell — which is exactly what the arms below (`the bound ended this worker`, the
retry, the outside-write reading, the review and the gate) read.

## Alternatives the evidence eliminated

- **A new arm file (`worker-arm.sh`), as the worktree unit did.** Eliminated by the row itself: `phases.tsv:29` already
  names `child.sh`, and the worktree unit had to *change* its row's owner to `worktree-arm.sh`. A new file here would
  move the owner away from the file that already holds `run_child`, `render_prompt` and `worker_prompt_bound_check` —
  the four calls this body is made of — and would need a new source in the entry, a new `layout.tsv` row and new
  `shared.tsv` sources for names it would then read from a file it no longer stands in.
- **Leaving the body and changing the row's owner to `run.sh`.** Refused by the requirement: an owner SHALL NEVER be
  the entry.
- **Lifting the outside-write reading (`run.sh:1085`) in the same change.** Eliminated by scope: it is the item arm's
  decision site, read after the child has ended, and not the child this unit's title names. The owner's 2026-12-05
  split of #1186 exists for that disagreement; the region is a unit of its own.

## Blast radius

`tools/loop/child.sh` +77, `tools/loop/run.sh` −61/+4, and three declaration files: `layout.tsv` owns
`worker_phase`, `phases.tsv`'s `item` row at order 4 declares what the arm reads and writes, and `shared.tsv`
declares the name, moves `change_readiness_of` out of the entry's reads with its only caller, and adds `child.sh` to
the callers of `loop_die` and `loop_state` and the readers of `measure_cmd` and `pre_gate`. The suite gains one case
(`run-8.sh`, dispatched from `loop-case-index.sh`) and one mutation record
(`1226.1`, with 9.3's expression following the `run_child` line into `child.sh`). No other engine file, prompt,
fixture or guideline moves.

The behaviour the entry has is the behaviour the arm has: `evidence/arm-vs-region.log` shows the deleted region's
statements and the added arm's, comments and indentation aside, differing only by the function's own header and its
closing brace.

## Rollback

The revert of the eight files. No file is created outside the change directory, so a revert leaves no orphan; the case
and the mutation record name the arm, and the record's expression would then find no `worker_phase` to rename, which
`loop-mutations.sh --check` refuses rather than silently skipping.
