# Design — a boundary does not re-plan an item in flight

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`cmd_queue` (`tools/loop/state-queue.sh:208-212` on the base) writes `.queue = ($q | map(select(issue not in
.items)))`: it excludes only the issues the run has finished (`tools/loop/state-item.sh:521` records an item in
`.items` at closure). An item still worked is in `.live[]` (`tools/loop/state-item.sh:33`) with a `lock`, and closure
only deletes the lock and sets `ended` (`tools/loop/state-item.sh:584`); it is not in `.items`, so the boundary
re-read re-queues it while its child runs.

## The single fix

In `cmd_queue`, the exclusion set becomes `.items[].issue` plus the issues of active `.live[]` rows (`lock != null`).
For each incoming queue issue that is in the active `.live[]` set and not in `.items`, the write emits one stderr
line through `loop_note`: `queue: refused #<issue> — the run holds it in flight`. STDERR is where the pre-screen keeps
it, because `tools/loop/prescreen.sh:1368` redirects the queue verb's stdout to `/dev/null`.

Alternatives eliminated by the evidence: relying on `tick` to skip locked `.live[]` rows is eliminated because the
queue itself is still re-planned and `.queue` is what the report and later passes read; recording the refusal in the
state is eliminated because the issue asks for one line and the state already holds `.live[]`/`.items`; dropping
ended `.live[]` rows without checking `.lock` is eliminated because `done` keeps ended rows in `.live[]` forever and
would refuse nothing new while hiding the in-flight distinction.

## Blast radius

`tools/loop/state-queue.sh` (one queue write); `tools/loop/tests/cases/run-9.sh` and
`tools/loop/tests/loop-case-index.sh` (one case and its index row); `tools/loop/tests/loop-mutations.sh` (one
mutation record); `tools/loop/layout.tsv` (two rows raised for the lines the case and the guard added);
`guidelines/Backlog.recipes.md` section 7d (one paragraph); the `agent-issue-loop` delta. No other
state writer or consumer changes; `.items`, `.live`, `.excluded`, `.queue`'s shape and `.run.prescreen` keep their
shape.

## Rollback

Remove the active-`.live[]` term from the exclusion set and the stderr refusal loop from `cmd_queue`, remove the
case, its index row and the mutation record, and drop the guideline paragraph and the capability delta.
