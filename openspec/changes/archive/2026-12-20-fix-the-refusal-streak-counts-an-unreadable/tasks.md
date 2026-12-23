# Tasks — an unreadable tracker is no refusal in the streak

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/state.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `state#anUnreadableTrackerIsNoRefusal`: two `blocked` records with verdict `unreadable` do not stop
      `state.sh next`, one refusal after them is the first of its own pair, and two refusals still stop the run.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'state#anUnreadableTrackerIsNoRefusal'` fails on the
      base with `two unreadable blocks do not stop the run: expected '0', got '3'` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-20T03:28:55Z`).

## 2. The fix and its record

- [x] 2.1 `tools/loop/core/Budget.java` — read the record's `verdict` beside `result` and `stopReason` in the streak
      loop, excluding `unreadable` as `bound` already is; update the javadoc and the comment in
      `tools/loop/state-queue.sh` beside `cmd_next_head`.
      Verify: the new case passes and `state#aBlockAtTheRunsBoundIsNoRefusal` stays green.
- [x] 2.2 `guidelines/Backlog.recipes.md` section 7d and `openspec/changes/fix-the-refusal-streak-counts-an-unreadable/specs/agent-issue-loop/spec.md`
      — update the paragraph and requirement: an unreadable block spends no place in the refusal streak, the
      queue walks at 0 s and 0 tokens an item, and ends on `queue empty`.
      Verify: `tools/check-doc-routes.sh` and `tools/check-openspec-hygiene.sh` accept the edited documents.
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — add mutation 982.1 dropping the verdict clause and asserting
      `state#anUnreadableTrackerIsNoRefusal` fails.
      Verify: `bash tools/loop/tests/loop-mutations.sh --check` names 982.1 and its case fails under the mutation.
- [x] 2.4 `tools/loop/layout.tsv` — raise the three bounds for the edited scripts (`tests/cases/state.sh` 1467,
      `tests/loop-case-index.sh` 832, `state-queue.sh` 219), each with the reason in its note.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` passes.

## 3. Verification

- [x] 3.1 Run the focused case green, the gate's structural checks for the touched paths
      (`driver#everyCaseDeclaresTheFilesItCanReach`, `driver#noEngineFileExceedsItsBound`, `bash -n`,
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-todo-references.sh`,
      `tools/check-doc-values.sh`, `tools/check-case-names.sh`, `tools/check-openspec-hygiene.sh`,
      `openspec validate fix-the-refusal-streak-counts-an-unreadable --strict`), and
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-refusal-streak-counts-an-unreadable --root .`
      before archiving; copy the logs and XMLs into `evidence/` and into the item's directory.
      Verify: each passes and `evidence-check: PASS`.
