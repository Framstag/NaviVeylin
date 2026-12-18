# Proposal — a base that carries an unpublished landing is refused

## Why

On 2026-12-15 two items were adopted and closed as "a previous attempt finished this item and was merged, not re-run".
The merges happened on the local base — `2aa4c6e95` (cherry-pick of #959) at 15:29:02Z and `2db10610`
(fast-forward of #965) at 15:28:53Z — and at 15:52:30Z the base was reset to `42170d7a`, twenty-four minutes later,
before either was published. Neither patch reached `origin/main`, and neither case is in the tree today.

Nothing was written that said so: the two items read `CLOSED status/fixed-by` with a comment naming their branches
and commits, `tools/loop/report.sh` counted two landings, and `git log --grep='#959'` on the base answers nothing.
The loss was found two days later by hand, comparing the base against the item records.

The loop already owes the publish (`#1018`: "the run publishes the base it landed on"), so the missing piece is not
a publish. It is the state *between* the merge and the publish: a base that carries a landing its remote does not
have, which any `git reset`, `git checkout -B` or a person's tidy-up removes without a word.

## What changes

- `tools/loop/run.sh` — the pre-flight refuses a base branch that carries commits its remote's base branch does not,
  naming them and the command that publishes them, instead of starting items on a base that only exists here.
- `tools/loop/state.sh` — the report reads `done --merged-sha` against the same comparison, so it names a landing
  the remote does not carry as unpublished rather than counting it as landed.
- Two cases: `run#theBaseAheadOfItsRemoteIsRefused` and `land#anUnpublishedLandingIsNamed`.

## What this does not do

It does not publish anything itself, and it does not stop a person from resetting a base they mean to reset: it makes
the state visible before a run works on it, and it keeps the record honest afterwards. A landing made by hand on the
local base is the same state, and it is refused by the same reading.

surface: 1 requirement added, 2 cases added (`run#theBaseAheadOfItsRemoteIsRefused`, `land#anUnpublishedLandingIsNamed`),
whose count `git rev-list --count origin/main..main` on the base re-takes.

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d
