# Design — read a landing claim against the remote base branch

LOOP-ROUTE: guidelines/Backlog.md §4

## Root cause

`tools/issues/close.sh:168` and `tools/loop/lib.sh:703` resolved the base branch by its local name
(`${base_branch}^{commit}` / `${base_ref}^{commit}`). `merge-base --is-ancestor` against local `main` accepts any
commit the working copy carries, including one `origin/main` never received (`#1620`, `aad747128`), so a closure
claimed a landing the remote did not hold. `tools/loop/run.sh:741` already reads `refs/remotes/origin/<base>` for
its own ahead-of-remote refusal; the closure paths did not.

## The single fix

Resolve the base commit from `refs/remotes/origin/<base>` in both places. A missing remote-tracking ref is the
existing "no base branch resolves" refusal (`not-on-base` / return 3), never a fallback to the local branch.
`tools/loop/labels.sh:283` names `origin/<base>` in its refusal detail. A commit on local `main` and not on
`origin/<base>` refuses; a commit on `origin/<base>` closes even while local `main` holds an unpublished commit.

## Blast radius

- `tools/issues/close.sh`: base-commit lookup only; the `merge-base --is-ancestor` check, every other write path
  and the refusal's reason are unchanged. The refusal sentence now names the ref it read
  (`refs/remotes/origin/<base>`) beside the base branch.
- `tools/loop/lib.sh`: `loop_landed_on_base`'s base lookup only; its four return values keep their meaning. Two
  comment lines added, `tools/loop/layout.tsv` bound raised 1 632 → 1 634.
- `tools/loop/labels.sh`: refusal text names `origin/<base>`; the file's length is unchanged.
- Cases: new `close#aLandingClaimTheRemoteDoesNotCarryIsRefused` (the fixture points
  `refs/remotes/origin/main` at the base, refuses a commit only local `main` carries, then points the
  remote-tracking ref at that commit and closes); `labels#closeRefusesACommitTheBaseDoesNotCarry` gains the
  local-only-refused arm; its bound rises 323 → 337.
- Mutations: A1.7 and 99.2 put the local-branch lookup back and the named cases go red; 892.1 realigned to the
  `tools/loop/layout.tsv` `run.sh` bound already at HEAD (2733 → 2742).
- `guidelines/Backlog.md` §4 I19 states the remote-tracking ref and cites the new case and mutations.
- `tools/feature-list/specs.json` needs no row: the delta introduces no capability id; `issue-backlog` and
  `agent-issue-loop` are already classified.

No compiled file changes; verification is the focused shell cases, both mutations, the gate's structural checks
and the single gate run.

## Alternatives eliminated

- **Refusing every closure while local base is ahead of its remote** was rejected: the owed behaviour closes a
  commit `origin/<base>` carries even while local `main` holds an unpublished commit
  (`close#aLandingClaimTheRemoteDoesNotCarryIsRefused`), and the issue states either reading against
  `origin/<base>` or refusing ahead-base, not both. Reading the claim against the remote-tracking ref satisfies
  both arms directly.
- **Falling back to the local branch when `origin/<base>` does not resolve** was rejected: that is the defect
  itself when no remote ref exists; a claim against an unreadable base is the existing `not-on-base` refusal,
  not a silent fallback to local.
- **Changing the `loop_landed_on_base` return codes** was rejected: callers distinguish an unresolvable commit (2)
  from an unresolvable base (3) and the message is tested.
