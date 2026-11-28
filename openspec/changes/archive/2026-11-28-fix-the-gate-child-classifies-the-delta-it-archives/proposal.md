# The gate child classifies the capability its own change archives

## Why

`tools/loop/prompts/worker-tail.md:12` states the tail's whole brief — "You therefore **do not** diagnose, plan,
re-plan or repair" — and `tools/loop/prompts/worker-tail.md:100` states the write ban that follows from it: "The tail
writes no path outside the change's `evidence/` directory". The child that reads a red gate is therefore the one child
of the loop that may not repair the change it is blocking. Issue #914 is that cost: #898's gate went red on one
assertion of its own bookkeeping — `every shipped spec id must be named by tools/feature-list/specs.json expected:<[]>
but was:<[settings-surface, settings-taxonomy]>`, two capability specs the change itself had added — and the item was
recorded `blocked` at `step change-restore`, with 19.22 M cache-read tokens, 496 calls and 33 m 51 s spent, and a
3.1 MB / 69-file patch kept aside. That run's `state.json` and `gate.log` are no longer in this tree
(`.pi/issue-loop/items/898/` holds the reports only), and what survives corroborates it:
`.pi/issue-loop/items/898/review-answer-2.md:10` records that "main's own classification of the two settings ids
landed afterwards (`2c6e0627`, #922)", and that the round's answer was to merge and re-gate on a tree where main
carried the lines — classification the loop's own phases never made.

**Root cause, in one sentence:** the classification line a change owes for the capability its own delta introduces —
`guidelines/FeatureList.md:175`, "a capability is classified in the change that writes its delta", and §9's first
bullet — is owed by a phase that has already ended, while the gate child, which completes the change before the gate
(`tools/loop/prompts/worker-gate.md:81`) and is the last child that may write the tree, names no classification among
what it completes.

**The red test:** two prompt cases, both red on the base commit. `prompt#theGateChildClassifiesItsOwnDelta` fails with
`'tools/feature-list/specs.json' not found in: # Gate child — phase E, the item's one gate`
(`evidence/red-on-base-case-1.log`, 2026-11-20T22:41:19Z, origin: `items/914/events.jsonl`), and
`prompt#theClassificationArmIsBoundedToTheDelta` fails on the phrases the bound names: the kept
`evidence/red-on-base-case-2.log` is a run of an earlier version of that case (`'no id this change does not
introduce' not found`), and the case as it now stands is carried by `evidence/base-phrase-count.log`
(`worker-gate.md  not this step  0`, a zero being the red it asserts). A shell
suite has no JUnit XML of its own (`.pi/skills/revert-check/SKILL.md`, "When the gate is a shell self-test, not
Gradle"): the tally is the suite's own line, `loop-selftest: 1 of 1 cases failed`, once per run, and the cases' logs
are the evidence.

**The owning requirement:** `agent-issue-loop`, and none of its requirements owns this rule — the ones that name the
gate child decide what it completes in order, not what the completion contains. The delta ADDs two requirements, one
scenario each: "The gate child names the capability its own change introduces" and "The classification arm is
bounded to the change's own delta".

**The owning guideline section:** `guidelines/FeatureList.md` §4, which owns the rule the arm performs; the edit this
diff owes there names the child that performs it, beside the sentence that already says who owes the line.

LOOP-ROUTE: guidelines/FeatureList.md §4

surface: 2 cases added, 0 rewritten, 0 fixtures realigned — tools/look.sh 'feature-list/specs.json' (173 matches in 106
files, of which 4 live files hold the rule: `guidelines/FeatureList.md`, `tools/gen-feature-list.sh`,
`app/src/test/java/com/naviveylin/featurelist/ShippedSpecClassificationTest.kt` and `tools/loop/tests/loop-cases.sh`;
the rest is `openspec/changes/archive/`).

## What changes

- `tools/loop/prompts/worker-gate.md` — step 2 gains an item `c.`, the bounded classification arm, between the
  mechanical pointer check and the archive, which becomes `d.` and still runs before the gate.
- `tools/loop/prompts/gate-own.md` — the one-child shape's completion gains the same bounded arm between the pointer
  check and the archive, so both skeletons that hand a child its gate name the line (the pre-gate review's blocking
  finding).
- `guidelines/FeatureList.md` §4 — one clause naming the child that performs the owed classification in the loop,
  in both shapes.
- `tools/loop/tests/loop-cases.sh` — the two cases, their `LOOP_SHELL_CASES` rows and their dispatch arms; the first
  case reads both skeletons, `worker-gate.md` and `gate-own.md`.
- `tools/loop/loop.conf` — `LOOP_WORKER_PROMPT_MAX_BYTES` 29 000 → 30 000, with the reason beside it: the arm is text
  in both skeletons and the composed worker prompt every turn re-sends grew to 29 523 B, which the case
  `run#theWorkerPromptFitsItsBudget` read against the old bound and failed.

## The second attempt, 2026-11-28

The first attempt's gate (`items/914/gate.log`) went red on three cases the change's own file declares —
`run#aCorrectiveRoundIsHandedTheCorrections`, `run#childPastItsContextBoundIsCut` and
`run#aWorkerAtItsCheckpointIsContinuedBeforeTheBound` — and the tail could not repair them (issue #914's own subject).
The recorded decision on the item (`decision: A`) is to fix and land rather than re-diagnose or waive, and the cause is
one line of this change: `gate-own.md` named the delta directory as `openspec/changes/{{CHANGE_NAME}}/specs/`, but the
worker prompt is rendered without a `CHANGE_NAME` key, so `{{` reached the child and the round's case
`every placeholder in the round-2 worker's prompt is substituted: '{{' should not appear in: …` failed on the very
prompt this change had just widened. Both skeletons now name the directory without a placeholder the run does not
substitute — `openspec/changes/{{CHANGE_NAME}}/specs/` in the deferred shape, `{{CHANGE_ROOT}}/openspec/changes/<name>/specs/`
in the one-child shape — and the three cases pass with the change present (`items/914/green-run-cases.log`).
