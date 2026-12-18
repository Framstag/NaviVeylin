# Design — a base that carries an unpublished landing is refused

## The reading

One comparison, taken once at the pre-flight and once at the run's end: `git rev-list origin/<base>..<base>`. A
non-empty answer is a base that carries commits its remote does not, and after a landing it is the landing. The
comparison costs one ref read and no fetch — the remote-tracking ref is what the last fetch saw, and a fetch here
would be a network call in a path that must run offline.

## The refusal

The pre-flight already refuses a project tree that is not clean (`#798`) and a worktree that is dirty; this is the
same kind of refusal one level up, and it names what a person does about it:

```
LOOP-STOP: the base carries 2 commit(s) origin/main does not — a landing that was not published:
  2aa4c6e95 fix: the-eligibility-gate-asks-whether-an-ite (#959) — archive with its evidence
  2db10610 fix: the-clause-that-exempts-a-refusal-s-loop (#965) — archive with its evidence
publish it (git push origin main) or drop it deliberately, then start the run
```

A run that started over it would work items on a base that exists in one clone, and the next `reset`, `checkout -B`
or `git clean` ends those landings with no record — which is the shape that cost #959 and #965 two days of untruth.

## The record

`state.sh done --merged-sha` already writes the landing's commit. The report reads it against the same comparison, so
`merged finished attempts: 2` gains the qualifier `of which unpublished: 1` when the base is ahead of its remote. A
closure whose commit the remote does not carry is then visible in the run's own report rather than only in a
reflog.

## Why not refuse the reset itself

There is no hook in this repository that could: a person's `git reset` is not the loop's, and a pre-commit or
pre-rebase hook that refuses it would refuse every legitimate one. The loop owns the run's start and the run's
report, so those are the two places it can speak.

## Open decisions

none
