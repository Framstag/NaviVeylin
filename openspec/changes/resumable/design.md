# Design — the class, the read, and who decides

## D1 — The class is read off the branch, not off a second record

The item is cut and its work is on the branch, so the fact the successor acts on is `branch-state`'s answer
`interrupted`: `commit-interrupted` writes the tree the clock ended under a `Loop-Interrupted:` commit, and that
commit is durable in git while the run's own state file is replaced wholesale by the next run. A class kept only
in the state would be read by nobody. `resumable` is therefore the *name* a reader gets — the fifth cut class
beside `bound`, `child-failed`, `uncommitted` and `unverified` — and the branch is the record both sides read.

## D2 — The arm decides, the verb acts

`start-item` is handed an attempt or it is not, and it infers nothing: a start handed no attempt keeps renaming an
`interrupted` branch aside and cutting fresh, which is what keeps the verb testable without a run and keeps the
decision where the run's intent is. `worktree-arm.sh` is that arm: it asks `branch-state` for the item's own branch
and hands the attempt when the answer is `interrupted`. `--attempt` was already the flag for the one caller that
read a refusal (`#1586`); this is the second caller, and the same arm is reused.

## D3 — No bound key beside the class

`state.sh done` accepts `--bound-key` and `--bound-value` beside `bound` alone, and that refusal is deliberate, so
a `resumable` cut carries no key: the class says the bound's own consequence — the branch the successor continues
— and the report's bound rate counts every `cut` by its result, so these items stay in that total. The bound's
mechanism is still readable from the item's own note.

## D4 — The class is separate from the mechanism the run enforced

`stop_reason` stays `bound` for every arm between the bound and the write — the delivery arm, the bound key, the
note, the too-wide hold — and only the class a reader sees is the narrower word. Setting `stop_reason` to
`resumable` where the bound is detected would have moved the delivery and the hold out from under items that must
keep them.
