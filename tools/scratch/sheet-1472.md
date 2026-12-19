# #1472 A boundary whose reading cannot be taken has no arm that keeps its queue and records the failure

**What you are choosing** — whether the finished work for #1472 is carried onto today's base and landed after one test run, or discarded and written again, or retired.

**Recommendation: A** — finish the branch: replay its commit onto today's base, commit its change record, run the loop's test run once, and land it. Risk Medium: the fix has never passed a full test run and its replay touches three files main also changed. Solves full: the fix, its guard case and its requirement land; only the undiagnosed race that reddened the first test run stays out of this item's scope.

**Solved means** — the run keeps the queue it holds when the tracker cannot be read at the moment between two items, records the failure and its exit status, and stops naming the failed reading instead of ending on "queue empty"; shown by the guard case `run#aBoundaryWithoutAReadingKeepsItsQueue` failing on the base and passing with the change.

**If you choose nothing** — #1472 keeps its decision label and the queue keeps its slot (11 items wait); the branch stays 3 commits behind main and falls further behind; the engine still ends a run politely on an unreadable tracker.

## What the item states

- **Observed** — a boundary whose pre-screen cannot answer has no arm that keeps the queue it holds and records the reading it could not take; the call's status is discarded at `tools/loop/run.sh:1038`, so a reading that failed is not distinguished from a reading that found nothing.
- **Evidence** —
  - measured 2026-12-19 (branch `fix/issue-1472-a-boundary-whose-reading-cannot-be-taken`, head `2c1a5f938fcb`, one commit, 10 files): adds `pre_screen_boundary` (`tools/loop/prescreen-arm.sh`), `state.sh prescreen-failed <status>` writing `.run.prescreen` and never touching `.queue`, case `run#aBoundaryWithoutAReadingKeepsItsQueue`, requirement "A boundary whose pre-screen cannot answer keeps the queue it holds", guideline paragraph, mutation `1472.1`.
  - measured from the item's logs 2026-12-19T08:17:33Z: red-on-HEAD XML `tests=1 failures=1`; after-change `PASS run#aBoundaryWithoutAReadingKeepsItsQueue`; mutation 1472.1 red then green.
  - measured from the gate log 2026-12-19: the one full gate run on that branch: `tests=1249 failures=1`, the single failure `state#initAndShowRoundTrips` dying on `tools/loop/state.sh: Zeile 1221: Syntaxfehler: Unerwartetes Dateiende` — a length neither the base (1798 lines) nor the change (1812 lines) has; the tree's file answers `bash -n` clean now; the gate child's log line reports the base measure `tests=303 failures=0`. Gate wall time from the step list ≈ 15 min.
  - measured now: `worktree.sh branch-state 1472 fix/issue-1472-…` reads `diverged` — 1 commit ahead of base `72db74f11`, 3 behind `main` (`e5bcc65b5`); the branch commit carries no archived change, so it is not `adoptable` even after a replay; main's 3 commits touched 3 of the branch's 10 files (`tools/loop/layout.tsv` rows, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`).
  - measured now: the change record exists only locally, in `.pi/worktrees/loop/openspec/changes/fix-a-boundary-without-a-reading-keeps-its-queue/` (proposal, design, tasks all `[x]`, spec delta, evidence except a green gate log). The last attempt (run `2026-12-19T08:12:57Z`): 231 calls, ~6.8M tokens, ~25 min phases.
- **Why it matters** — an outage that reads as "no items" ends the run politely and wrongly; the stop reason blames an empty queue when the tracker was unreadable, and the queue the run held is not kept.
- **What the user sees** — no app screen changes. Today: when the tracker cannot be read between two items, the loop stops saying the queue was empty and drops the queue it held. After: the loop keeps its queue, records that the reading failed and its exit status, and says so in its stop reason. Affects unattended runs and the operator reading a run's report.
- **Settled, not to reopen** — 2026-12-18 21:49: unarchive the change and add the missing shared-name declaration before one fresh gate run (a waiver rejected: the shared-name contract was a real invariant break). 2026-12-19 06:29: the earlier branch (`ae2304d2c860`) set aside and the item worked again (produced the current branch). 2026-12-19 08:58: one gate re-run on the unchanged tree authorized; rejected: treating the red as this change's defect (the file length matched neither tree state) and a waiver (base measure green, no red-before proof).
- **The decision actually being asked** — the recorded escalation is the run's branch boilerplate ("branch … carries a commit the run's base does not — a previous attempt's work is on it"), not a design fork. The fork: the previous attempt's fix is already written and passes its focused checks; the base moved 3 commits since, so the loop will not adopt it by itself. Finish it (carry its commit onto today's base, commit its change record, run the gate once — the re-run you already authorized — and let the loop adopt and merge it), or set it aside and work the item again from scratch, or retire it. The item's own design options are settled; nothing here reopens them.

## Options

### A — Finish the branch and land it (added; the tree's adoption path, not the escalation's boilerplate)
- **What you get** — the fix already written lands after one test run: the loop keeps its queue when the tracker cannot be read at the item boundary, records the failed reading and stops naming it; #1472 closes as fixed; no new worker pass.
- **Does it solve it** — full; residue: the transient corruption of `state.sh` that reddened the first gate (a length matching no tree state) is not diagnosed or fixed, which is a separate phenomenon outside this item.
- **Outcome** — full: closes the observation in full and removes the cause; one Medium risk (gate never green, replay over 3 shared files).
- **How you'll know** — the next gate run reports `failures=0`; the loop adopts and merges the branch; `gh issue view 1472` reads `status/fixed-by`; main carries `fix: a-boundary-whose-reading-cannot-be-taken (#1472)`.
- **Risk** — Medium: the fix has never passed a full gate run, and its replay touches three files main also changed.
  - *If it is wrong and nobody notices* — the gate reddens again on the same cause, or a replay conflict is resolved wrongly (a layout bound or case-index row dropped).
  - *Who it would hit* — the loop engine and every later item's gate; #1472.
  - *Can it be undone* — yes, one revert commit on main; the branch is pushed to origin.
  - *What would catch it* — the gate's structural checks and the loop's self-test (they check layout, shared-name and case-index rows) before the merge; CI on main after.
- **For the architect** — rebase `fix/issue-1472-a-boundary-whose-reading-cannot-be-taken` onto `main` (`e5bcc65b5`), commit the archived change `2026-12-19-fix-a-boundary-without-a-reading-keeps-its-queue` with its evidence including the green `gate.log`, run the gate once on the result (≈15 min), then `tools/issues/answer.sh 1472 --continue --decision "A — adopt the finished branch; do not set it aside"`; the pre-screen reads `adoptable`, excludes with the branch as evidence, `adopt_finished_exclusions` cherry-picks onto `main` and closes #1472. Files: the 10 in the branch commit + `openspec/changes/archive/2026-12-19-…/`. Rounds to land: 1.
  **Example:** `worktree.sh branch-state 1472 fix/issue-1472-a-boundary-whose-reading-cannot-be-taken` today → `diverged`; after the replay and the record commit, with a green gate log in the evidence dir → `adoptable 2026-12-19-fix-a-boundary-without-a-reading-keeps-its-queue gate.log`, and the next pre-screen prints `adopted: branch fix/issue-1472-… · commits 2c1a5f938… · change 2026-12-19-fix-a-boundary-without-a-reading-keeps-its-queue · evidence gate.log` (unmeasured until run).

### B — Set the branch aside and work the item again (what the branch answer does today)
- **What you get** — the same end state if it works: a fresh worker writes the fix again on a branch cut from today's base, a gate run proves it, and #1472 closes; the current commit is kept under a leftover branch no run merges.
- **Does it solve it** — full for the observation, but it re-buys work already written: the last attempt cost 231 calls, ~6.8M tokens, ~25 min phases, and the same gate race can redden the new attempt.
- **Outcome** — recounts: closes the item but pays a whole worker pass again for work already written and verified on its focused cases, and leaves the branch rule unchanged.
- **How you'll know** — a new `fix/issue-1472-…` head off today's main, a gate run `failures=0`, #1472 `status/fixed-by`, and a new `loop/leftover/issue-1472-…` branch.
- **Risk** — Medium: the fresh worker must re-derive everything the first attempt proved (the shared-name row, the mutation) and the race that reddened the first gate can recur.
  - *If it is wrong and nobody notices* — the redo drops a detail the first attempt had (as happened on 2026-12-18 21:33 when the shared-name row was missing), caught by the gate's own cases.
  - *Who it would hit* — the run's time and spend; #1472.
  - *Can it be undone* — the first commit stays on the leftover branch.
  - *What would catch it* — the gate's `driver#everyCaseDeclaresTheFilesItCanReach` and the loop self-test; a repeated red gate asks you again.
- **For the architect** — `answer.sh 1472 --continue` quotes the branch question (branch + `head 2c1a5f938fcb`), so the next pre-screen matches `branch_question_answered`, runs `worktree.sh set-aside` (renames to `loop/leftover/issue-1472-…-<utc>`), and `start-item` cuts a fresh branch from base for a new worker. Files: the same 10 again; gate ≈15 min. Rounds to land: 2–3 (worker pass + gate + possible rework).
  **Example:** `git branch --list 'fix/issue-1472-*'` today → one branch at `2c1a5f938`; after the answer and the next run → `loop/leftover/issue-1472-a-boundary-whose-reading-cannot-be-taken-<utc>` plus a new `fix/issue-1472-…` from `e5bcc65b5` (unmeasured until run).

### C — Retire #1472
- **What you get** — #1472 leaves the queue and its decision label; the branch stays unmerged; the engine keeps ending a run on "queue empty" when the tracker cannot be read at the item boundary.
- **Does it solve it** — no: the observation stays, and the finished fix is one commit away from landing.
- **Outcome** — no: the observation stays.
- **How you'll know** — #1472 reads `status/retired`; a tracker outage at the item boundary still ends a run politely.
- **Risk** — Medium: a hole that was already fixed on a branch is left in the engine.
  - *If it is wrong and nobody notices* — a run that hits an unreadable tracker ends on "queue empty" while holding work; nobody notices until work is lost.
  - *Who it would hit* — every unattended run; the parent change's task 1.4 stays undone.
  - *Can it be undone* — yes: a new item, or reopen; the branch is still there.
  - *What would catch it* — nothing would; the failure looks like an empty queue.
- **For the architect** — `answer.sh 1472 --retire --evidence <proof>` closes not-planned; branch `2c1a5f938` stays for `prune-landed`; `run.sh:1038` on main keeps `|| true`. Gate minutes 0; rounds to land: 0.
  **Example:** `git show 2c1a5f938` stays unmerged, `#1472` → `status/retired`, `tools/loop/run.sh:1038` on main still reads `bash "$LOOP_DIR/prescreen.sh" >&2 || true` (measured).

### Park — let it wait (do nothing)
- **What you get** — #1472 keeps its decision label and its queue slot; nothing moves.
- **Does it solve it** — no; the queue keeps growing and the branch falls further behind main.
- **Outcome** — no: the observation stays.
- **How you'll know** — `decisions.sh` still lists #1472 with the branch question; nothing on main changes.
- **Risk** — Low to do, High to keep: every run re-reads the same question and nothing catches the drift.
  - *If it is wrong and nobody notices* — the branch falls further behind; the fix lands later or never.
  - *Who it would hit* — the queue (11 items wait, one slot spent on #1472) and the engine.
  - *Can it be undone* — any later answer.
  - *What would catch it* — nothing would.
- **For the architect** — `answer.sh 1472 --park --decision "park — …"` writes the answer and moves nothing; the item stays `agent/needs-decision` + `status/on-hold`. Gate minutes 0; rounds to land: —.
  **Example:** the queue reading after a park prints `parked: <first clause>` for #1472 instead of the branch question; the branch head stays `2c1a5f938`, `behind` stays 3 and grows with each main commit (measured 3 today).

## Criteria

| criterion | A | B | C | park |
|---|---|---|---|---|
| closes the stated observation | yes — the fix commit and its guard case land | yes — a redo lands the same fix | no — the fix stays unmerged | no |
| what you stop seeing | the branch question on #1472; the engine ends politely on an unreadable tracker | the same question, after a full redo | the question; the hole remains | nothing |
| what it costs in the loop's rounds | 1 gate run (≈15 min), no worker pass | 1 worker pass (231 calls, ~6.8M tokens) + gate (≈15 min) | 0 | 0 |
| risk if it is wrong | Medium — never gate-green; 3 shared files replayed | Medium — the redo can lose what the first attempt proved; the race recurs | Medium — a fixed hole left in the engine | High to keep — drift, nothing catches it |

## Risk

| | A | B | C | do nothing |
|---|---|---|---|---|
| risk level, and the clause | Medium — gate never run green; replay touches 3 files main also edited | Medium — redoing proven work; the race can recur | Medium — a finished fix discarded | High to keep — the item keeps its label and the queue keeps its slot |
| if it is wrong | a red gate repeats or a replay conflict drops a row | a detail the first attempt proved is lost | the hole stays, unnoticed until an outage | the state you are already in |
| undone at | one revert commit on main | the leftover branch keeps the commit | a new item or reopen | — |
| caught by | the gate's structural checks and self-test; CI | the gate's shared-name case and self-test | nothing would | nothing |

## The two views (architect)

**Short term**

| option | gains | costs | rounds to land | what breaks if it is wrong |
|---|---|---|---|---|
| A | fix lands on one gate run | rebase over 3 shared tabular files, archive + evidence commit, ≈15 min gate | 1 | red gate repeats; replay conflict |
| B | the designed path, no hand repair | full worker pass + gate; leftover branch | 2–3 | redo loses a proven detail |
| C | the queue loses the item | the hole stays | 0 | outage reads as an empty queue |
| park | nothing | slot held, branch ages | — | drift |

**Strategic**

| option | removes the cause, or re-counts it? | survives the next items that hit the same mechanism? | effect on the invariants (`guidelines/Backlog.md` §4) |
|---|---|---|---|
| A | removes it — the boundary arm and its guard case land | yes — the guard case and mutation 1472.1 stay in the suite for every later boundary reading | a guarded invariant gains its case and its mutation; the item closes with its branch merged |
| B | removes the symptom, buys the work again | yes for the suite, no for the wasted attempt | same guard case, one more leftover branch |
| C | neither — the hole survives | no | guard case absent; the parent change's task 1.4 stays undone |
| park | neither | no | unchanged; measured: 3 of the 11 queued items (1472, 1478, 1482) wait on this same branch-question wording |

## Recommendation

**Recommendation: A** — finish the branch: replay it onto today's base, commit its record, run the gate once and let the loop adopt and merge it; the fix is already written and passes its focused checks, and the re-run you authorized on 2026-12-19 08:58 has never happened. Risk Medium: the fix has never passed a full gate run and its replay touches three files main also edited. Rejected: B because it pays a whole worker pass (231 calls, ~6.8M tokens) again for a fix already written and verified on its focused cases; C because the observation stays and a finished commit one step from landing is discarded; park because it holds a decision slot and the branch falls further behind main (3 commits today). First sign it is going wrong: the rebased branch's gate reddens again on the same `state.sh` syntax error or on a replay conflict in the three shared tabular files.
<!-- recommend: continue -->

## The score (0–10, the last block)

<!-- decision-scores -->
| option | points | outcome | anchor |
|---|---|---|---|
| A | 8 | full | closes the observation in full, removes the cause; Medium risk (gate never green, replay over 3 shared files) |
| B | 6 | recounts | closes it, but pays a whole worker pass again for work already written and verified — work undone later |
| C | 2 | no | the observation stays: the boundary arm absent, the finished commit discarded |
| park | 1 | no | the observation stays; nothing catches the drift and the slot is held |
