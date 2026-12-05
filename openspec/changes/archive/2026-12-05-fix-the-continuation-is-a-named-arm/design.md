# Design — the item's continuation becomes `child.sh`'s two bodies

- LOOP-ROUTE: guidelines/Backlog.md §7a

## The root cause

`phases.tsv:30` names `child.sh` as the owner of the `item` row at order 5, and the entry carried the body that
performs it at `run.sh:1005-1080` of the base `9cf616e9`. The row's claim and the tree's shape therefore contradicted
each other, and neither of the two cases that read the column could tell: a row is refused only when its owner holds no
function at all, and `child.sh` holds several. The entry, meanwhile, carried seventy-one lines of a phase body — a
deadline, an applier, a prompt and a child — inside the item loop, beside the arms it enters.

The chain this change continues had already lifted the same contradiction out of three other sites — the pre-screen
(#1183), the worktree and each item's start (#1185) and the worker (#1226) — and each lift was one function in the file
its row already named. This is the fourth, and the arm the worker child's own context bound hands the item to.

## Why two bodies and not one

The region is not one body: it decides whether the chain continues at all (`the deadline has passed`), and only then
does it start a child. A single function would have to answer both questions in one status, and a `0` would mean "the
child went fine" and "the chain ended on its own clock" at once — the entry could not map that back onto `break`
without re-deriving the arm's own reason.

So the region splits along the edge it already has: `continuation_prep` is everything up to and including the prompt
render, and `continuation_phase` is the child, its step and the ceiling reading. The first sets
`continuation_continue`; the second is the one whose status the entry maps onto `break`, which is the shape the
`phases.tsv` requirement states for a body that leaves the entry's loop: `bash` does not carry `break` through a call,
so the edge comes back as a value.

The loop itself stays in the entry — `continuations_done`, `continuations_max` and the `while` condition that re-reads
`worker_exit`/`worker_report`. The cap is the *chain's* own bound (issue #1022), not a thing the arm decides, and the
condition is read from names the arm leaves set after every call, so keeping it in the entry is what makes a second
continuation possible at all.

## The names the bodies leave

The bodies assign the names the entry's outcome arms read after the loop — `worker_exit`, `worker_report`,
`worker_prompt`, `continuation_too_wide`, `continuation_phases` — without `local`, because bash assigns in the caller's
shell: that is exactly how `worker_phase` (#1226) hands its own child's exit back. The names the two bodies share with
each other (`continuation_continue`, `continuation_patch`, `continuation_step`, `continuation_files`,
`continuation_hunks`, `continuation_paths`) are assigned the same way, because the second body reads what the first
prepared and a `local` would end at the first body's return.

## What does not change

Behaviour. The bodies are the deleted region's own text, comments and indentation aside
(`evidence/arm-vs-region.log`), and the only differences are the two headers, the two closing braces, the `return`s the
edges became and the two `if`s that read them — a `[ "$continuation_too_wide" -eq 1 ] && break` becomes
`return 1` from the phase, and the entry's `|| break` takes the edge. The prompt a continuation is started from, the
step it records and the report it writes are the ones the entry wrote.

The declarations follow the bodies rather than the other way round: `layout.tsv`'s `child.sh` row owns the two names
and states the file's own length as its bound; `shared.tsv` declares what the two files now share; `phases.tsv`'s
`item` row at order 5 already names `child.sh` and already declares the patch it reads and the prompt/report it writes,
so it moves no line.
