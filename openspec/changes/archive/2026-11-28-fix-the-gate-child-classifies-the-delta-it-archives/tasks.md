# Tasks — the gate child's classification arm

- [x] 1. Add the two cases, their `LOOP_SHELL_CASES` rows and their dispatch arms to
      `tools/loop/tests/loop-cases.sh`, and take the red proof on the base commit:
      `bash tools/loop/tests/loop-selftest.sh --case 'prompt#theGateChildClassifiesItsOwnDelta'` and the same with
      `--case 'prompt#theClassificationArmIsBoundedToTheDelta'` — each `1 of 1 cases failed`, both logs kept as
      `evidence/red-on-base-case-1.log` and `evidence/red-on-base-case-2.log` (2026-11-20T22:41:19Z, origin:
      `items/914/events.jsonl`), and every phrase whose absence makes the two cases red counted absent in the base
      commit's skeletons in `evidence/base-phrase-count.log`. The kept `evidence/red-on-base-case-2.log` is a run of
      an earlier version of that case (`'no id this change does not introduce' not found`); the case as it now
      stands is carried by `evidence/base-phrase-count.log` (`worker-gate.md  not this step  0`).
- [x] 2. Add the arm to `tools/loop/prompts/worker-gate.md` step 2 as `c.`, and renumber the archive step to `d.`;
      verified by the two cases above, now `PASS` (`evidence/green-case-1.log`, `evidence/green-case-2.log`) and by
      `prompt#thePhasePromptsCarryTheirOwnRoute`, which reads every repository path the four skeletons name
      (`evidence/green-route.log`).
- [x] 3. Name the performing child in `guidelines/FeatureList.md` §4, in the bullet that states who owes the line;
      verified with `tools/check-doc-values.sh` (`evidence/check-doc-values.log`) and `tools/check-doc-routes.sh`
      (`evidence/check-doc-routes.log`), both green, and `git diff --stat` names no other section of the file.
- [x] 4. Structural checks in place of a build, because this change compiles nothing: `tools/check-openspec-hygiene.sh`
      (`evidence/check-openspec-hygiene.log` — red on five other open changes' missing `x-issue:`, none of them this
      change, which carries `x-issue: 914`), `openspec validate
      fix-the-gate-child-classifies-the-delta-it-archives --strict` (`evidence/openspec-validate.log`, valid) and
      `driver#everyCaseDeclaresTheFilesItCanReach` for the two new declarations
      (`evidence/green-declarations.log`).
- [x] 5. Take the change's own numbers with `./tools/loop/measure.sh --change
      fix-the-gate-child-classifies-the-delta-it-archives` (`evidence/measure.txt`: `scenarios=2 cases=2 unnamed=0`,
      the suite's `cases=509`) and run the mechanical pointer check
      `bash tools/loop/evidence-check.sh <the change directory> --root .` (`evidence/evidence-check.log`, PASS).
- [x] 6. The gate child's, not this phase's: complete the change — its evidence, its pointers and its archive — before
      the gate, and run the project's gate once.
- [x] 7. Apply the pre-gate review in one pass (`items/914/pre-gate-review.md`, 1 BLOCKING + NOTEs): the same bounded
      arm added to `tools/loop/prompts/gate-own.md`'s completion so the one-child shape owes no line by no phase,
      `prompt#theGateChildClassifiesItsOwnDelta` extended to read both skeletons, the delta's scenario made
      shape-general, the guideline clause made shape-general with its dangling verb finished (NOTE 8), the pointer
      `tools/loop/prompts/worker-gate.md:80` → `:81` in `proposal.md` and `design.md` (NOTE 4), `cases=499` → `509` (NOTE 1), the
      phrase-count claim narrowed and the stale red log's carriage named (NOTEs 2, 3), the timestamp's origin named
      (NOTE 6) and the requirement count corrected to two (NOTE 7). NOTE 5 (pointer resolving only in the project's
      own tree) and NOTE 9 (MODIFIED-vs-worded-non-exhaustive) need a claim or a decision the change does not carry —
      left as open points under the gate line.
- [x] 8. The second attempt's reds, fixed at their cause: `gate-own.md` named `openspec/changes/{{CHANGE_NAME}}/specs/`
      and the worker prompt is rendered with no `CHANGE_NAME`, so `{{` reached the child; the one-child shape now
      names `{{CHANGE_ROOT}}/openspec/changes/<name>/specs/`. Verified by the three cases that were red —
      `run#aCorrectiveRoundIsHandedTheCorrections`, `run#childPastItsContextBoundIsCut`,
      `run#aWorkerAtItsCheckpointIsContinuedBeforeTheBound` — now `PASS` (`evidence/green-run-cases.log`).
- [x] 9. The bound the arm's text now meets: `LOOP_WORKER_PROMPT_MAX_BYTES` 29 000 → 30 000, because the composed
      worker prompt measured 29 523 B and `run#theWorkerPromptFitsItsBudget` failed against the old value
      (`evidence/green-worker-prompt-budget.log`). The two prompt cases' red proof is re-taken on the run's own base
      `72a89c1c`: each fails with the base prompts in place (`evidence/red-on-base-case-1.log`,
      `evidence/red-on-base-case-2.log`) and the phrases whose absence makes them red are counted absent there
      (`evidence/red-on-base-72a89c1c.log`).
