# #1483 The pre-screen reads branch-state again after the boundary pass before asking the branch question

**What you are choosing** — whether the pre-screen stops asking you about a branch that the loop's own rebase repairs is done as part of the boundary repair item, or as its own item later (it was parked on 2026-12-19 06:29Z waiting for that repair, and the repair item has since been split into children).

**Recommendation: A** — fold the pre-screen re-read into the boundary-repair child (#1497) and retire #1483. Risk Medium: that child gains the pre-screen and its case file (~70 lines across 3 files), the shape #1481 was cut for. Solves full: the observation ends in one landing, and nothing is left owed.

**Solved means** — a branch that differs from the base only because the base moved is rebased by the pass, the pre-screen's second reading answers a state the run may work, and no question is filed on the item; a dry run writes nothing and a branch whose rebase conflicts keeps the question. Observable: the next run's pre-screen queues an item whose branch was only behind the base instead of asking the owner about it, and the case `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` is green.

**If you choose nothing** — the item keeps `agent/needs-decision` and its recorded condition "until #1481's boundary pass lands", but #1481 was split into five children on 2026-12-19 06:30–06:32Z and will not land itself; #1483 sits in the queue (8 of the cap's 10 candidate slots spent) and the owner is still asked the branch question for a branch a rebase answers.

## What the item states
- **Observed** — the pre-screen asks the owner "branch X carries a commit the run's base does not" for a branch that differs from the base only because the base moved; a rebase answers that without a person. The item is excluded and parked.
- **Evidence** — claimed by the item: #1459's evidence (pre-screen excluded #1432 and #1115 with that question) and #1459's recorded decision of 2026-12-18T12:42:25Z (re-read branch state after the boundary pass has had its chance; a conflicting branch keeps the question). Measured on this tree 2026-12-19: the pass is still absent at HEAD `e5bcc65b5` — the boundary calls only `poll.sh` then `loop_state tick`, `rebase_conflicting_requests` does not exist, and the rebase helper has one caller (request creation); the pre-screen reads branch state once.
- **Why it matters** — a person is asked a question the run can answer itself, and the item stays out of the run until they do; the item holds one of the 10 candidate decision slots (measured: 11 labelled, 8 eligible candidates).
- **What the user sees** — no screen: nothing on the map, the route or the car surface. The app's owner (the person driving the loop) stops getting a question about a branch the loop repairs itself, and sees the item worked instead of parked.
- **Settled, not to reopen** — 2026-12-19 06:29Z: park #1483 until #1481's boundary pass lands; folding into #1481 was refused because #1481 had already hit the context bound at 250 202 tokens and a bigger change is the shape that ends too-wide.
- **The decision actually being asked** — the recorded escalation's fork ("park, or fold and retire") is reopened on a changed tree: #1481 has been split into #1491, #1492, #1493, #1494 and #1497 (all open, eligible, next-up), the boundary-pass child is #1497, and the too-wide ground of the 06:29 rejection no longer applies to a narrow child. Measured: none of the five child bodies names the pre-screen or the branch-state read (0 matches across all six bodies), so the split dropped this part; the change's own proposal still names the pre-screen re-read in "The change".

## Options

### A — fold it into the boundary-repair child and retire #1483
- **What you get** — the pre-screen stops asking you about branches a rebase answers, in the same landing as the boundary repair; #1483 leaves the decision queue.
- **Does it solve it** — full; nothing is left owed beyond the child landing, and #1483's requirement, scenario and case move into that child's change.
- **Outcome** — full: closes the observation in full, Medium risk, nothing left owed.
- **How you'll know** — the change `a-standing-request-is-rebased-at-the-boundary` archives carrying the requirement "The pre-screen asks the branch question only after the pass" and the case is green; #1483 is closed as retired.
- **Risk** — Medium: the child takes on the pre-screen and its ~1 400-line case file on top of its own work — the shape its parent was cut for at the context bound.
  - *If it is wrong and nobody notices* — the child is cut at the context bound again and #1483 is already closed; the work is recovered only from this answer's text.
  - *Who it would hit* — the #1497 child's round, and every item whose branch is only behind the base (the question keeps being asked).
  - *Can it be undone* — yes, one tracker write re-files #1483 from the answer comment.
  - *What would catch it* — #1497's own verdict: a bound cut names the split, and the missing case is visible in its tree.
- **For the architect** — add to #1497's change: `prescreen.sh` sources `leftovers.sh` and calls `rebase_conflicting_requests` under the `write` guard before the candidate list, `shared.tsv` gains the `rebase_conflicting_requests` row, the case `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` plus its index line, and the spec requirement/scenario the change's own recovered spec already declares; ~70 lines across 3 files plus the spec; gate minutes unmeasured (loop self-test is offline); rounds to land 0 extra over #1497's own.
  **Example:** the #1481 killed patch already carries both halves — the pre-screen hunk (+source, +`rebase_conflicting_requests` call) and the 60-line case — with the spec at patch lines 1071–1120; the in-tree `specs/agent-issue-loop/` is empty, so the spec text lives only in that patch → folded: #1497's worker adds the hunk, the spec and the case; retired: #1483 closed.

### B — keep it parked, pointed at #1497
- **What you get** — the boundary repair lands alone and narrows its child; the pre-screen re-read is its own item after that lands; the queue shows a condition a reader can check ("#1483 lands after #1497").
- **Does it solve it** — full, later; residue: a whole second item cycle (worker, review, gate) for ~70 lines, and the change's proposal still names the pre-screen re-read unless it is trimmed.
- **Outcome** — recounts: closes it but across two landings, and buys a second item round for the same change's work.
- **How you'll know** — #1497 lands; #1483 is answered `continue` after it; its case goes green on a later run.
- **Risk** — Low: nothing is written now; the item keeps its decision slot (8 of 10 candidates) and waits.
  - *If it is wrong and nobody notices* — #1483 waits a cycle longer, or is re-cut as its own item.
  - *Who it would hit* — the owner, who keeps being asked the branch question until the second landing.
  - *Can it be undone* — yes, one answer.
  - *What would catch it* — the change's proposal names the pre-screen re-read; a reviewer reading the archived change sees it missing.
- **For the architect** — park comment names #1497; no file touched; gate minutes 0 now, one child gate later (unmeasured); rounds to land 1 extra item (worker pass + review + gate).
  **Example:** #1483's queue line changes from `parked: Park: #1483 lands after #1481's boundary pass` to `parked: #1483 lands after #1497`, and #1497 keeps its own scope → #1497 lands, then #1483's worker opens `prescreen.sh` + `tests/cases/prescreen.sh` and lands the hunk + case.

### C — fix the pre-screen on its own now
- **What you get** — the pre-screen stops asking the branch question today: when a branch is only behind the base it replays the branch onto it with the rebase verb the tree already has (landed 2026-12-19 08:27 for #1482), then reads the state again.
- **Does it solve it** — partial; residue: the published request on the forge stays conflicting (nothing republishes it from the pre-screen), a second rebase site exists beside #1497's pass, and the item's declared case/spec ("after the boundary pass") no longer describes it.
- **Outcome** — partial: the question stops but a second mechanism re-counts the cause and the published request stays unrepublished.
- **How you'll know** — a pre-screen on a diverged branch leaves it fast-forward-able and files no question, with the pass still absent from the boundary.
- **Risk** — Medium: two sites rebase branches and only one republishes the request.
  - *If it is wrong and nobody notices* — a branch is rebased locally without its published request being republished, so the forge still reads conflicting.
  - *Who it would hit* — every item whose branch is only behind the base and has a standing request.
  - *Can it be undone* — yes, delete the call (~10 lines).
  - *What would catch it* — review would see the case rewritten to a shape the item's record does not name.
- **For the architect** — `prescreen.sh` calls `worktree.sh rebase-onto` for a `diverged` branch and re-reads `branch-state`; 2 files + a rewritten case; gate minutes unmeasured; rounds to land 2–3 (worker + review + gate).
  **Example:** a branch with 1 commit ahead and 1 base commit behind (measured in the #1483 test shape) → prescreen rebases it locally, `branch-state` reads `unfinished`, no question; the PR on the forge still reads `CONFLICTING` until the next boundary pass republishes it — unmeasured against a live forge.

## Criteria

| criterion | A | B | C |
|---|---|---|---|
| closes the stated observation | yes — second read after the pass, in the change that already names it | later — after #1497 lands and a second item works it | partly — the local rebase answers the question; the published request stays conflicting |
| what you stop seeing | the stale branch question, and #1483 in the queue | #1483 in the queue only after #1497 lands and #1483 is answered again | the stale question only |
| rounds to land | 0 extra over #1497's own (its child carries ~70 lines more) | 1 extra item after #1497 | 2–3 now |
| risk if it is wrong | Medium — the child opens two more big files and could be cut at the bound | Low — no code now; #1483 waits, the change's proposal drifts | Medium — a second rebase site that does not republish |

## Risk

| | A | B | C | do nothing |
|---|---|---|---|---|
| risk level, and the clause | Medium — the child gains two ~1 400-line files, the shape #1481 was cut for | Low — nothing changes now; one slot and one cycle wait | Medium — two rebase sites, one republishes | — |
| if it is wrong | child cut at the bound again, #1483 already closed | #1483 waits a cycle, or is re-cut | a branch rebased locally, its request still conflicting on the forge | the item keeps its label and its slot; #1481 was split and its condition never becomes true |
| undone at | re-file #1483 from this answer (one write) | one answer | delete the call (~10 lines) | — |
| caught by | #1497's verdict and the missing case in its tree | the change's proposal naming the re-read a reviewer would see missing | review sees the case rewritten | nothing |

## The two views (architect)

**Short term**

| option | gains | costs | rounds to land | what breaks if it is wrong |
|---|---|---|---|---|
| A | the pass and the re-read land once; #1483 out of the queue (8 → 7 candidates) | files: `prescreen.sh` (~10 lines), `shared.tsv` (1 row), `tests/cases/prescreen.sh` (~60 lines), spec/tasks + case index; gate minutes unmeasured; refusals added: 0; decisions still parked: 10 labelled / 7 candidates | #1497's own (worker pass + review + gate), 0 extra | child cut at the bound; work recovered from the answer comment |
| B | #1497 stays narrow | 3 files + spec in a second landing; decisions stay 8/10 until then | #1497's own + one item (worker + review + gate) | later landing, proposal drift |
| C | works today, no dependency on #1497 | 2 files + a rewritten case; second rebase site; decisions 8 → 7 | 2–3 now | local rebase without republish |

**Strategic**

| option | removes the cause, or re-counts it? | survives the next items that hit the same mechanism? | effect on the invariants (`guidelines/Backlog.md` §4) |
|---|---|---|---|
| A | removes it — one pass, one re-read, one change | yes: measured 0 of the 5 #1481 children names the pre-screen, so no other owner collides; the change's proposal already names the re-read | the change record stays honest: proposal, spec and case agree |
| B | re-counts it — the same change's work is split over two items and a second cycle | no: depends on a second item not being re-cut | the change's proposal names work its archive would lack |
| C | re-counts it — a second rebase site beside the boundary pass | no: every later rebase change must touch both | one request-republish site becomes two |

## Recommendation

**Recommendation: A** — fold the pre-screen re-read into #1497 and retire #1483. Risk Medium: the child gains the pre-screen and its case file (~70 lines, two ~1 400-line files opened), the shape #1481 was cut for. Rejected: B because it splits one change's work over two landings for ~70 lines and leaves the proposal naming work it did not do; C because it adds a second rebase site that does not republish the request. First sign it is going wrong: #1497's child hits the context bound again with the pre-screen hunk not landed.
<!-- recommend: retire -->

## The score (0–10, the last block)

<!-- decision-scores -->
| option | points | outcome | anchor |
|---|---|---|---|
| A | 8 | full | criteria: closes the observation in full; risk Medium and nothing left owed |
| B | 6 | recounts | strategic: closes it across two landings, one change's work split into two item rounds; risk Low |
| C | 4 | partial | does it solve it: partly — the question stops, the published request stays conflicting and a second rebase site exists |
| do nothing | 1 | no | do nothing: the pointer names #1481, which was split and will not land; the item holds a decision slot (8/10) |
