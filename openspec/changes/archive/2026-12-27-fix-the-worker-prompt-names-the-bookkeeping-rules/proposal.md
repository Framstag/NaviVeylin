# Proposal — the worker prompt names the engine's bookkeeping rules before the gate

## Why

**Observed ✗.** The three rules that decide most of this engine's gate reds are facts a worker child meets only
through the gate: a file grown past its `tools/loop/layout.tsv` bound needs its row raised in the same commit with
the reason beside the number; a case needs its arm in `tools/loop/tests/loop-case-index.sh` and its row in its cases
file; a moved name two engine files share needs `tools/loop/shared.tsv` regenerated. `tools/loop/prompts/worker.md`
names none of the three, so the child that would have obeyed a rule had no way to read it.

**Root cause, one sentence.** The worker prompt skeleton states the gate's procedure but not the three engine
bookkeeping rules the gate enforces, so a child learns each only from the refusal of a tree it has already finished.

**The red test, on HEAD.** `prompt#theBookkeepingRulesAreInThePrompt` in `tools/loop/tests/cases/prompt.sh` renders an
item's worker prompt and asserts it names the layout bound, the arm and the row a case owes, and the command that
regenerates `shared.tsv`. It failed before the checklist was added
(`evidence/red-on-HEAD.xml`, 2026-12-21T00:04:09Z; tests=1 failures=1) and passed after
(`evidence/after-change.xml`, 2026-12-21T00:05:15Z; tests=1 failures=0).

**Owning requirement.** `agent-issue-loop` — "A worker prompt names the engine's bookkeeping rules before the gate"
(`specs/agent-issue-loop/spec.md` in this change), whose scenario is the case above.

**Owning guideline section.** `guidelines/BuildGate.md` section 2a "Agent iteration protocol" — its lines 67-76
already own the rule for a `tools/loop/**` delta (read the file's row, the case declaration follows the owner); this
change adds the pointer the prompt lacked and states no new rule, so it owes no edit there.

LOOP-ROUTE: guidelines/BuildGate.md §2a

## What changes

- `tools/loop/prompts/worker.md` gains a short "engine's bookkeeping rules, before the gate" checklist naming the
  three rules.
- `tools/loop/loop.conf` raises `LOOP_WORKER_PROMPT_MAX_BYTES` and records why beside the key.
- `tools/loop/layout.tsv` raises the rows of the two files this change grows, with the reason beside each number.
- `tools/loop/tests/cases/prompt.sh` adds the red case; `tools/loop/tests/loop-case-index.sh` adds its arm.
- `openspec/specs/agent-issue-loop/spec.md` gains the requirement.
