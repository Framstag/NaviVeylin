# Design — the block, the verb, the repeat

## D1 — The block's writer is the worker prompt, not a second reader

The rule reads a block that no engine file writes. The choice was between adding a producer inside
`answer_what_the_rule_settles` (parse the sheet's prose and synthesise scores) and making the child write what its
own escalation owes.

The child is the only party that knows the options it weighed, so the prompt states the block's shape — the two
lines the checker reads and the table — and the loop stays a reader of what its children write. A synthesised
block would be the loop's arithmetic standing in for the child's, which is exactly the shadow the rule's own
`outcome` column exists to keep apart.

The bracket is stated with the block (`full` 8–10, `recounts` 6–7, `partial` 4–5, `no` 0–3) because the checker
refuses a row whose points sit outside the bracket its outcome implies, and a prompt that names the block without
the bracket writes sheets that are refused.

## D2 — The transition is the verb the sheet's recommendation names

`answer.sh` takes its `outcome` from a verb and treats `--recommended` as the shadow: it records what the fork's
arithmetic would have chosen and applies nothing. Handing the reader `--recommended` alone therefore produced an
answer comment with no state change — the failure mode the run log shows, where the item was commented on and
stayed a candidate.

So the loop passes the verb: `--park` for `park`, and `--retire --evidence "<rows>"` for `retire`, where the rows
are the arithmetic's own `row:` lines. `retire` closes, so it carries the closure's evidence like any other
closure; `park` writes its answer and moves no label, which is what a park means.

`continue` and `device` are not passed: the profile enables `park` and `retire` only, and a recommendation naming
an outcome the profile does not enable is not the rule's to perform.

## D3 — The repeat needed no code, and the attempt to add one is recorded

A skip over a comment that is already an answer was written first, on the reading that the rule would otherwise
answer its own answer every run. The record for it (`1749.2`) went **green under the mutation**: with the skip
removed the case still passed, because the rule reads `.comments[-1].body` and, once the answer is written, that
comment is the answer rather than a sheet. The skip was removed with its record, and the case keeps the assertion
it could not falsify — a settled escalation is not answered twice, which now holds by construction.

The general lesson is the one the record set exists for: a branch nobody can redden is not a guard, and writing the
mutation is what told the two apart.

## D4 — Why the case lives in chunk 5

`tools/loop/tests/cases/run-9.sh` is at its 1 200-line bound (`driver#theGroupIsCutIntoChunksItCanBeReadIn`), so
the case is appended to chunk 5 and its row declared in `tools/loop/tests/loop-case-index.sh`. The fixture project
carries no `tools/issues/`, so the case links the engine's tooling into it once, committed, and the tree the run
reads stays clean.
