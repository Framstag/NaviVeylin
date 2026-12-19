# #1478 The repeat-read refusal keys on the path and not on the range delivered, so a ranged read of lines the child never got is refused with a pointer to the whole file

**What you are choosing** — whether to finish the fix already written on the parked branch and land it after one gate run, or set that branch aside and write the fix again from scratch, or retire the item.

**Recommendation: A** — finish the branch: shorten the over-bound requirement you already ordered shortened, archive the change with its evidence, replay its one commit onto today's base (clean 3-way merge measured), run the gate once, and let the loop adopt and merge it. Risk Medium: the gate has never been green on this change and the replay touches four files main also edited in its five newer commits. Solves full: the fix, its guard case and its requirement land; nothing of the item's scope is left out.

**Solved means** — 4 629 repeat-read refusals (3 002 ranged, 64.9 %) over 215 of 268 item streams; gone means a ranged read of lines the child was never handed is served, a refusal names the range and size the child actually holds, and a whole read of a held path is still refused (`repeat#aRangedReadOfUndeliveredLinesIsServed` green, the census quoted before and after in the change's evidence).

**If you choose nothing** — the branch stays five commits behind main and falls further behind with each base commit; #1478 keeps its decision label and holds one of the 11 decision slots, and every run re-reads the same branch question.

## What the item states
- **Observed** — the repeat-read refusal keys on the file path alone and records the raw file's line count and size before the delivery bound cut it, so a worker asking for lines it was never handed is refused and pointed at the whole file it only holds the first part of; 3 002 of 4 629 refusals were ranged reads (`mode=lines:N-M`).
- **Evidence** — claimed in the body: 4 629 refusals, 3 002 ranged (64.9 %), 215 of 268 streams, from `.pi/issue-loop/items/*/events.jsonl`; measured in this tree 2026-12-19: `tools/pi-trim-result.mjs:428-470` on main still sets `entry.lines`/`entry.size` from the raw result and refuses on `read.path`; branch `fix/issue-1478-the-repeat-read-refusal-keys-on-the-path` head `9a64b86fd8b1` (one commit, 6 files, +175/−12) carries the fix, case `repeat#aRangedReadOfUndeliveredLinesIsServed`, requirement, guideline paragraph, case-index and mutation rows; the change record `fix-a-ranged-read-of-undelivered-lines-is-served` exists only locally in `.pi/worktrees/loop/openspec/changes` (untracked, 6/6 tasks `[x]`, evidence: red-on-HEAD fails, after-change `PASS repeat#aRangedReadOfUndeliveredLinesIsServed`, mutation, census log reading 4 787 refusals / 3 093 ranged over 273 items / 218 streams after); the one gate run (2026-12-18, 570 s step sum) reported `tests=1250 failures=0 errors=1` — `tools/check-openspec-hygiene.sh`, 290 over-bound requirements vs baseline 289 — because the edited requirement body grew 481 → 948 characters; `worktree.sh branch-state 1478 <branch>` → `diverged` (1 ahead, 5 behind main `e5bcc65b5`); 4 of the 6 branch files were also changed on main (`guidelines/Backlog.recipes.md`, `openspec/specs/agent-issue-loop/spec.md`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`), `git merge-tree ad3430f06 main 9a64b86fd` → 0 conflict markers; the attempt cost 209 turns and ~21.9 M tokens (summed `message_end` usage in `events.jsonl`); no reviewer report exists in the item directory; queue count 11 (`decisions.sh --count`).
- **Why it matters** — two thirds of the refusals cost a worker a turn and a context round-trip, and the fix is one gate run away from landing while the item holds a decision slot.
- **What the user sees** — no app screen, map, search or car surface changes. Today: the loop's worker sessions get refused a read of lines they were never given, with a pointer to a whole file they only hold the start of, and fall back to a shell read. After: the ranged read is served, the refusal names what the worker actually holds, and only a true repeat is still refused. Who is affected: the loop's worker sessions and the operator paying for the runs (209 turns and ~21.9 M tokens spent on this item's first attempt).
- **Settled, not to reopen** — 2026-12-19T06:29: shorten the change's over-bound requirement so shipped requirements return to 289 and re-run the gate; rejected: raising the recorded baseline to 290 (a ratchet raised over a bound is a cap in name only) and waiving the red (the red sits on the change's own path). The item's design is settled too: the fix, its guard case, the unchanged count bound and the before/after census are its acceptance and are implemented in the branch commit.
- **The decision actually being asked** — the recorded question is the run's start-up branch refusal ("branch `fix/issue-1478-…` carries a commit the run's base does not — a previous attempt's work is on it (head 9a64b86fd8b1)"), boilerplate about the branch shape, not a design fork. The real fork: the previous attempt's fix is written and its focused cases, mutation and census are in the local change record; the gate ran red only on the over-bound requirement whose shortening you already ordered, and the base moved 5 commits since so the loop will not adopt the branch by itself. Finish it (shorten the requirement, archive the change with its evidence, replay onto today's base, run the gate once, let the loop adopt and merge), or set it aside and redo from scratch, or retire it.

## Options

### A — Finish the branch and land it (added; the tree's adoption path, not the escalation's boilerplate)
- **What you get** — the fix already written lands after one gate run: a ranged read of lines a worker was never given is served, the refusal names what the worker holds, only a real repeat is still refused; #1478 closes as fixed; no new worker pass.
- **Does it solve it** — full; no residue of the item's scope — the requirement shortening is the decision of record and is executed as part of it.
- **Outcome** — full: closes the observation in full; one Medium risk (gate never green on this change; replay touches four shared files).
- **How you'll know** — the next gate run reports `failures=0 errors=0`; the loop adopts and merges the branch; `gh issue view 1478` shows it closed with `status/fixed-by`; main carries the fix commit.
- **Risk** — Medium: the gate has never passed on this change, and the replay touches 4 of the branch's 6 files that main also edited in its 5 newer commits.
  - *If it is wrong and nobody notices* — the gate reddens again (hygiene or another step), or a replay of the four shared files drops a row (case-index, mutation, guideline or spec lines from main's newer commits).
  - *Who it would hit* — the loop engine and every later item's gate; #1478.
  - *Can it be undone* — yes, one revert commit on main; the branch is pushed to origin.
  - *What would catch it* — the gate's structural checks and the loop self-test before the merge; a merge the tree refuses is recorded as its own refusal (`leftovers.sh`'s `adoption-refused`); CI on main after.
- **For the architect** — shorten `openspec/specs/agent-issue-loop/spec.md:5606` body from 948 to ≤500 chars (base 481) → 290 returns to 289; archive the local change to `openspec/changes/archive/2026-12-19-fix-a-ranged-read-of-undelivered-lines-is-served/` with its evidence; commit with a subject naming `(#1478)` (`carried_change` requires the adding commit's subject to carry it); replay commit `9a64b86fd` onto `main` `e5bcc65b5` (3-way merge measured clean, 0 conflict markers); run the gate once (570 s step sum ≈ 9.5 min); then `tools/issues/answer.sh 1478 --continue --decision "A — …"`. Pre-screen reads `branch-state` `adoptable` → `adopt_finished_exclusions` merges and closes #1478. Files: the 6 in the commit + the archive directory. Rounds to land: 1.
  **Example:** `worktree.sh branch-state 1478 fix/issue-1478-the-repeat-read-refusal-keys-on-the-path` today → `diverged`; after the replay, the archived change commit and a green gate log in `evidence/` → `adoptable 2026-12-19-fix-a-ranged-read-of-undelivered-lines-is-served gate.log`, and the next pre-screen prints the adoption line and closes #1478 (branch-state `diverged` and 0-conflict merge are measured; the adoption is unmeasured until run).

### B — Set the branch aside and work the item again (what the branch answer does today)
- **What you get** — the same end state if it works: a fresh worker writes the fix again on a branch cut from today's base, a gate run proves it, and #1478 closes; the current commit is kept under a leftover branch no run merges.
- **Does it solve it** — full for the observation, but it re-buys work already written: 209 turns and ~21.9 M tokens were spent on the attempt, and the guard case, mutation and census are already in the local change record.
- **Outcome** — recounts: closes the item but pays a whole worker pass again for work already written and verified on its focused cases, and leaves the branch rule unchanged.
- **How you'll know** — a new `fix/issue-1478-…` head off `main` `e5bcc65b5`, gate `failures=0 errors=0`, #1478 closed as fixed, and a new `loop/leftover/issue-1478-…` branch.
- **Risk** — Medium: the fresh worker must re-derive everything the first attempt proved (case, mutation, census, ≤500 requirement) and the same gate path can redden again.
  - *If it is wrong and nobody notices* — the redo drops a detail the first attempt had (a mutation row, the census, the requirement length), caught by the gate's own cases and the hygiene bound.
  - *Who it would hit* — the run's time and spend; #1478.
  - *Can it be undone* — the first commit stays on the leftover branch.
  - *What would catch it* — the gate's structural checks (`driver#everyCaseDeclaresTheFilesItCanReach`, `loop-mutations.sh --check`, hygiene) and the loop self-test.
- **For the architect** — `answer.sh 1478 --continue` quotes the branch question (branch + `head 9a64b86fd8b1`), so the next pre-screen matches `branch_question_answered`, runs `worktree.sh set-aside` (renames to `loop/leftover/issue-1478-…-<utc>`), and `start-item` cuts a fresh branch from base for a new worker. Files: the same 6 again; gate 570 s ≈ 9.5 min. Rounds to land: 2–3 (worker pass + gate + possible rework).
  **Example:** `git branch --list 'fix/issue-1478-*'` today → one branch at `9a64b86fd`; after the answer and the next run → `loop/leftover/issue-1478-the-repeat-read-refusal-keys-on-the-path-<utc>` plus a new `fix/issue-1478-…` from `e5bcc65b5` (measured before; unmeasured after).

### C — Retire #1478
- **What you get** — #1478 leaves the queue and its decision label; the branch stays unmerged; worker sessions keep being refused ranged reads of lines they were never given.
- **Does it solve it** — no: the observation stays, and the finished fix is one gate run away from landing.
- **Outcome** — no: the observation stays.
- **How you'll know** — #1478 reads `status/retired`; the refusal notice still points a worker at the whole file.
- **Risk** — Medium: a hole already fixed on a branch is left in the engine.
  - *If it is wrong and nobody notices* — 64.9 % of repeat-read refusals keep costing worker turns in every loop item; nobody notices because the shell fallback still gets the text.
  - *Who it would hit* — every loop worker session; the operator paying for runs.
  - *Can it be undone* — yes: a new item or reopen; the branch is still there.
  - *What would catch it* — nothing would; the census that named it is not a gate.
- **For the architect** — `answer.sh 1478 --retire --evidence <proof>` closes it; branch `9a64b86fd` stays for `prune-landed`; `tools/pi-trim-result.mjs:428-470` on main keeps the raw-result ledger and path-only refusal. Gate minutes 0; rounds to land: 0.
  **Example:** `git show 9a64b86fd` stays unmerged, #1478 → `status/retired`, `tools/pi-trim-result.mjs:428` on main still keys the refusal on `read.path` (measured).

### Park — let it wait (do nothing)
- **What you get** — #1478 keeps its decision label and its queue slot; the queue's question line becomes `parked: …`; nothing else moves.
- **Does it solve it** — no: the state you are already in, plus one comment.
- **Outcome** — no: the observation stays.
- **How you'll know** — `decisions.sh` still lists #1478, now reading `parked: …`; nothing on main changes.
- **Risk** — Low to do, High to keep: every run re-reads the branch question and the branch falls one more commit behind each base move.
  - *If it is wrong and nobody notices* — the branch ages (behind 5 today), the fix lands later or never, and one of the decision cap's slots stays held.
  - *Who it would hit* — the decision cap on the next run; #1478.
  - *Can it be undone* — any later answer.
  - *What would catch it* — nothing would.
- **For the architect** — `answer.sh 1478 --park --decision "park — …"` writes the answer and moves no label; the item keeps `agent/needs-decision` + `status/on-hold`. Gate minutes 0; rounds to land: 0.
  **Example:** the queue line today "branch fix/issue-1478-… carries a commit the run's base does not (head 9a64b86fd8b1)" → after park "parked: <first clause>"; count 11 → 11 (11 measured today; post-state unmeasured).

## Criteria

| criterion | A | B | C | park |
|---|---|---|---|---|
| closes the stated observation | yes — the fix commit, guard case and requirement land | yes — a redo lands the same fix | no — fix stays unmerged | no |
| what you stop seeing | the branch question; worker sessions served a ranged read of undelivered lines | the same question, after a full redo | the question; the refusal remains | nothing |
| rounds to land | 1 gate run (570 s ≈ 9.5 min), no worker pass | 1 worker pass (209 turns, ~21.9 M tokens) + gate 570 s | 0 | 0 |
| risk if it is wrong | Medium — gate never green; replay touches 4 shared files | Medium — redo can lose what the first attempt proved | Medium — a fixed hole left in the engine | High to keep — drift, nothing catches it |

## Risk

| | A | B | C | do nothing |
|---|---|---|---|---|
| risk level, and the clause | Medium — gate never run green; replay touches 4 of 6 files main also edited | Medium — redoing proven work; the same gate path can redden again | Medium — a finished fix discarded | High to keep — the slot stays held and the branch ages (behind 5 and growing) |
| if it is wrong | a red gate repeats or a replay conflict drops a row | a detail the first attempt proved is lost | the hole stays, unnoticed until a census reads it | the state you are already in |
| undone at | one revert commit on main | the leftover branch keeps the commit | a new item or reopen | — |
| caught by | the gate's structural checks, self-test and adopt refusal | the gate's cases, self-test and hygiene bound | nothing would | nothing |

## The two views (architect)

**Short term**

| option | gains | costs | rounds to land | what breaks if it is wrong |
|---|---|---|---|---|
| A | the fix lands on one gate run | replay over 4 shared files (3-way merge clean, measured), archive + evidence commit, 570 s gate | 1 | red gate repeats; replay drops a row |
| B | the designed path, no hand repair | full worker pass + gate; leftover branch | 2–3 | the redo loses a proven detail |
| C | the queue loses the item | the fix stays unmerged | 0 | the hole remains |
| park | nothing | slot held, branch ages | — | drift |

**Strategic**

| option | removes the cause, or re-counts it? | survives the next items that hit the same mechanism? | effect on the invariants (`guidelines/Backlog.md` §4) |
|---|---|---|---|
| A | removes it — the fix, guard case and requirement land | yes — the guard case and mutation stay in the suite for every later ranged read | a guarded invariant gains its case and mutation; item closes with its branch merged and the before/after census in its archived change |
| B | removes the symptom, buys the work again | suite yes; the branch rule's shape (a finished branch on a moved base is a person's) stays as it is | same guard case, one more leftover branch, 209 turns and ~21.9 M tokens spent again |
| C | re-counts — nothing lands | no | none |
| park | re-counts — the question is relabelled parked | no | none |

## Recommendation

**Recommendation: A** — finish the branch: shorten the requirement as ordered on 2026-12-19, archive the change with its evidence, replay the one commit onto today's base (3-way merge measured clean), run the gate once, and let the loop adopt and merge. Risk Medium: the gate has never been green on this change and the replay touches 4 files main also edited. Rejected: B because it spends another 209-turn, ~21.9 M-token worker pass on work already written; C because it leaves a finished fix unmerged while the refusals continue. First sign it is going wrong: the re-run gate reports a red step again after the requirement is shortened, or a conflict drops a row from one of the four shared files.

<!-- recommend: continue -->

## The score (0–10, the last block)

<!-- decision-scores -->
| option | points | outcome | anchor |
|---|---|---|---|
| A | 8 | full | criteria row 1: closes it in full (fix, case and requirement land); risk Medium (gate never green; replay over 4 shared files) |
| B | 6 | recounts | criteria row 1: closes it but re-counts — re-buys a 209-turn, ~21.9 M-token pass and leaves the branch rule unchanged |
| C | 2 | no | criteria row 1: the observation stays and the fix is left unmerged; nothing would catch the drift |
| do nothing | 0 | no | baseline: the item keeps its label and the queue keeps its slot |
