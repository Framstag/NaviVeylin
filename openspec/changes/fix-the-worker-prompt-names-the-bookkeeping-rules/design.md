# Design — the worker prompt names the engine's three bookkeeping rules

- LOOP-ROUTE: guidelines/BuildGate.md §2a

## Root cause

`tools/loop/prompts/worker.md:1-309` is the child's whole instruction before the gate and names none of the three
engine bookkeeping rules — `./tools/look.sh 'layout\.tsv|shared\.tsv|loop-case-index' --path tools/loop/prompts` reads
`LOOK: 0 matches in 0 files`. A grown engine file, a new case without its arm and row, and a moved shared name
therefore become red only in the gate, after the child spent its context, and each miss turns into a decision the
owner has to answer.

## The single fix

One short section in `tools/loop/prompts/worker.md` names the three rules as a checklist:

- an engine file grown past its `tools/loop/layout.tsv` bound has its row raised in the same commit, with the reason
  beside the number; a row raised without its reason is refused;
- a case needs its arm in `tools/loop/tests/loop-case-index.sh` and its row in its cases file;
- a moved or new shared name needs `tools/loop/shared.tsv` regenerated from `layout_shared_awk … rows`.

The case `prompt#theBookkeepingRulesAreInThePrompt` renders the worker prompt with the suite's own `run_one_item` and
asserts those clauses, and its `# files:` line covers the prompt and the renderer path like the neighbouring prompt
cases. The two files that grow (`tests/cases/prompt.sh`, `tests/loop-case-index.sh`) get their `layout.tsv` bounds
raised in the same change with the reason, which is the first rule applied to this change itself.

## Blast radius

One prompt skeleton, one cases file, the case index, two `layout.tsv` bound rows and one spec delta. No engine script,
no profile value, no state field and no compiled file is touched. The composed prompt grows by a few hundred bytes;
the `LOOP_WORKER_PROMPT_MAX_BYTES` bound is checked by the suite and is either met or raised with its reason in
`tools/loop/loop.conf` beside the number.

## Rollback

Delete the checklist section from `tools/loop/prompts/worker.md`, the case body and row from
`tools/loop/tests/cases/prompt.sh`, the arm from `tools/loop/tests/loop-case-index.sh`, the requirement from the
change delta, and restore the two bound rows in `tools/loop/layout.tsv` (and the prompt bound in
`tools/loop/loop.conf` if it moved). Nothing reads the checklist, so no behaviour outside the prompt text and the
case changes.

## Alternatives eliminated

- **A paragraph in a guideline instead.** The child is started without the project's context files and reads a
  guideline only when routed to it; `guidelines/Backlog.md` section 7 and `guidelines/Backlog.recipes.md` section 7c already state
  these rules for a person, and the issue's evidence is that the child never reads them before the gate. The prompt
  is the one place every child reads before its first edit.
- **Putting the checklist in `tools/loop/prompts/worker-reference.md`.** The reference is read once when a question
  arises; a child that does not already know it owes a `layout.tsv` row or an index arm never asks the question.
  These rules must change behaviour before the first edit, so they belong in the prompt itself.
- **Having the gate name the repair instead.** That is the sibling decision issue #1488 names, separate from this
  item; it does not stop the first miss or the decision the miss raises.
