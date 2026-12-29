# Proposal — the worker prompt names the engine's three bookkeeping rules

- LOOP-ROUTE: guidelines/BuildGate.md §2a

## What Changes

`tools/loop/prompts/worker.md` carries a short checklist of the three engine bookkeeping rules that decide most gate
reds: a file grown past its `tools/loop/layout.tsv` bound has its row raised in the same commit with its reason beside
the number (a row raised without its reason is refused); a case needs its arm in
`tools/loop/tests/loop-case-index.sh` and its row in its cases file; and a moved or new shared name needs
`tools/loop/shared.tsv` regenerated from `layout_shared_awk … rows`. One case,
`prompt#theBookkeepingRulesAreInThePrompt`, holds the rendered worker prompt to that checklist, with its row in
`tools/loop/tests/cases/prompt.sh`, its dispatch arm in `tools/loop/tests/loop-case-index.sh`, and the two layout
bound rows raised to the files' new sizes. Additive: no compiled file, no engine script, no profile field.

## Why

**Root cause.** The worker prompt is the whole of what a loop child is told in place of the project's context files,
and `tools/loop/prompts/worker.md:1-309` names none of the three bookkeeping rules a gate red turns on — a child
meets them only through the gate that judges finished work, so a miss costs the item its context and the owner a
decision. Verified against the tree: `./tools/look.sh 'layout\.tsv|shared\.tsv|loop-case-index' --path
tools/loop/prompts` reads `LOOK: 0 matches in 0 files`, and the rules live only in the person-facing guidelines
(`guidelines/Backlog.md:488-496` for the two declarations, `guidelines/Backlog.recipes.md:1304-1310` for the case
index).

**Red test, verified on the base.** `prompt#theBookkeepingRulesAreInThePrompt` in
`tools/loop/tests/cases/prompt.sh:735` with its arm in `tools/loop/tests/loop-case-index.sh:297` fails on HEAD with
`the prompt names the layout bound a grown engine file raises: 'layout.tsv' not found in: # Worker — one item, phases
A–D` — XML `tests="1" failures="1"` (`2026-12-20T12:57:20Z`), `evidence/red-on-HEAD.log`,
`evidence/red-on-HEAD.xml`.

**Owning capability, requirement and guideline.** Capability `agent-issue-loop`; the delta adds one requirement
beside "A child carries its own route, and not the project's whole document" and names the case above. Guideline
section: `guidelines/BuildGate.md` §2a "Agent iteration protocol", which owns what a phase prompt carries. The three
rules themselves are already stated in `guidelines/Backlog.md` section 7 and `guidelines/Backlog.recipes.md`
section 7c, so no
guideline text is changed: this change only puts them in the prompt the child is started with, because the prompt is
all the child reads before the gate.

**Surface, counted before the plan.** `./tools/look.sh 'layout\.tsv|shared\.tsv|loop-case-index' --path
tools/loop/prompts` read `LOOK: 0 matches in 0 files`; `./tools/look.sh 'theBookkeepingRulesAreInThePrompt' --files`
read `LOOK: 0 matches in 0 files` on HEAD; `./tools/look.sh 'worker-prompt\.md' --files` read `LOOK: 163 matches in 64
files` (the prompt and the cases that assert it, archive included). One case added, 0 rewritten, 0 fixtures realigned;
one prompt skeleton edited, one cases row, one index arm, two `layout.tsv` bounds raised.

surface: 1 case added, 0 rewritten, 0 fixtures realigned — `./tools/look.sh 'worker-prompt\.md' --files`

## Impact

- `tools/loop/prompts/worker.md` — one short checklist section.
- `tools/loop/tests/cases/prompt.sh` — one case and its row.
- `tools/loop/tests/loop-case-index.sh` — one dispatch arm.
- `tools/loop/layout.tsv` — the bounds of the two files above raised with their reason.
- `openspec/changes/fix-the-worker-prompt-names-the-bookkeeping-rules/specs/agent-issue-loop/spec.md` — one ADDED
  requirement.
- No Android module, native boundary, profile field or engine script. Rollback: remove the checklist, the case row,
  body and arm, and the delta, and restore the two bound rows; nothing reads the checklist, so the tree returns to
  its previous state.
