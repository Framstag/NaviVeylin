# Design — the worker prompt names the engine's bookkeeping rules before the gate

## Root cause

A worker child meets the engine's three bookkeeping rules only through the gate: the gate runs after the child, on
the tree the child left, so a refusal is the child's first reading of a rule. Measured on the 2026-12-19/20 overnight
run, ten of thirty-one items ended `blocked` on this class. The prompt skeleton
(`tools/loop/prompts/worker.md`) states the gate's procedure and names none of the three rules, so a child that would
have obeyed one had no way to read it.

## The single fix

Add one short checklist to the worker prompt, before the "Grade your own diff" section, naming the three rules and
the command that regenerates the declaration:

- a file grown past its `tools/loop/layout.tsv` bound raises its row in the same commit with the reason beside the
  number, and a row raised without its reason is refused;
- a case needs its arm in `tools/loop/tests/loop-case-index.sh` and its row in its cases file;
- a moved or new name two engine files share needs `tools/loop/shared.tsv` regenerated from
  `layout_shared_awk <engine dir> rows`.

## Blast radius

- `tools/loop/prompts/worker.md` — the checklist. The prompt is re-sent on every turn of every item, so
  `tools/loop/loop.conf`'s `LOOP_WORKER_PROMPT_MAX_BYTES` moves with it, from 33 600 to 34 200 after the composed
  prompt was re-measured at 34 029 B, and the reason is recorded beside the key.
- `tools/loop/layout.tsv` — the rows of the two case files this change grows: `tests/cases/prompt.sh` to 752 lines
  and `tests/loop-case-index.sh` to 896 lines, each with the reason beside the number.
- `tools/loop/tests/cases/prompt.sh` and `tools/loop/tests/loop-case-index.sh` — the case and its arm.
- `openspec/specs/agent-issue-loop/spec.md` — the requirement, merged from this change's delta.

## The owning guideline section

`guidelines/BuildGate.md` section 2a "Agent iteration protocol" already owns the rule for a `tools/loop/**` delta: its
lines 67-76 say the row in `tools/loop/layout.tsv` holds the bound beside today's length, that `tools/loop/shared.tsv`
holds every name two engine files share, and that a case's `# files:` declaration follows the file that owns the
behaviour. The rule was owned and unstated where a child reads first; this change adds the pointer and no new rule, so
it owes no edit to the guideline.

## Alternatives eliminated

- **A gate message that names the repair.** The gate cannot run before the child, and naming the repair there is a
  separate change; this change carries the rule to the one place a child reads on every turn.
- **A separate reference file.** The prompt already renders one `worker-reference.md` beside it (issue #1082) for
  rules read once; the three bookkeeping rules are read on the turn a child edits a case or grows a file, so the
  prompt itself is where they belong.

## Rollback

Revert the change; the prompt returns to its previous text and the bound to its previous number. Nothing else reads
the checklist.
