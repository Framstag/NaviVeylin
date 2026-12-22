# Proposal — the bounds, the spend and the budget move behind the typed core

## Why

`loop-protocol-core-in-java` gives the loop one typed core and moves two protocol values into it: the run's state and
a child's verdict. Three values stay strings:

- **the bounds** — `child_cap`, `child_turn_bound`, `child_context_bound`, `child_checks_bound`,
  `child_agent_cmd_key` resolve a role's bound from up to three key shapes in shell, and nothing proves the matrix;
- **the spend** — `report.sh` re-sums a child's event stream in `jq` (47 call sites) for turns, tokens, the context
  worst case, tool calls, per role and per phase;
- **the budget** — `state.sh next` decides whether the run may work another item, and that decision is the one place
  a stringly comparison spends the run's remaining minutes.

This change finishes what the core started, so the protocol has one home rather than two. It lands after the core
because it needs its compile path, its case source and its verb dispatch.

## What Changes

- **`Bounds.java`** — (role, item class) → the key that applies, its value, and whether it fired. The five shell
  readers call the verb.
- **`Spend.java`** — the item's event stream folded once: turns, tokens, the context worst case, tool calls, per role
  and per phase, and the share after an item's first gate. `report.sh`'s spend lines are byte-identical.
- **`Budget.java`** — the arithmetic behind `state.sh next`, answering one decision object: which stop condition, if
  any, and what the next item may be paid for. `next` keeps its text and its exit codes 0, 3 and 6 — the run's pause
  path reads that text, so who *decides* does not change, only where the arithmetic lives.
- **The vocabulary moves with them**: the protocol's own words (`cut`, `blocked`, `bound`, `resumed`, `resume-at`,
  `verdict:`) are spelled in the core and in nothing else.
- **The boundary does not move.** Every script keeps its command line, its exit codes and its human output; each calls
  the core once per phase. A case body is changed for nothing.
- **Scope**: `tools/loop/**` only. No app code, no dependency, no build change, no profile key.
- **Not this change**: the state, the verdict, the compile path and the second case source — all
  `loop-protocol-core-in-java`, which lands first.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. `agent-issue-loop` gains three requirements, all new: the three remaining protocol values are typed, the
engine's command lines and exit codes are unchanged, and the protocol's vocabulary is spelled once. The shipped
requirements the bounds and the report's figures live in keep their text — this change moves where a value is
computed, not what it says.

## Impact

Code:

- `tools/loop/core/Bounds.java`, `Spend.java`, `Budget.java` (new).
- `tools/loop/core/LoopCore.java` — three verbs leave the "unknown verb" refusal.
- `tools/loop/run.sh` or its owner file — the five bound readers.
- `tools/loop/report.sh` — the spend lines, one call.
- `tools/loop/state.sh` — `next` prints what it printed; the arithmetic is the core's.
- `tools/loop/tests/loop-cases.sh` and `tools/loop/core/Cases.java` — the three Java cases and the three shell cases.

Guidelines and documents:

- `guidelines/Backlog.md` §7 — the core owns the bounds, the spend and the budget.
- `guidelines/Design.md` §12 — the worked example gains its second half.
- `guidelines/Build.md` §10k — the recipe reading a run's numbers reads the spend verb rather than re-summing.

Rollback: revert the commit. The scripts' command lines and exit codes are unchanged, so the rollback point is any
task boundary and no state shape migrates.

Costs to prove by measurement rather than assume:

- **the `jq` sites retired**, from `grep -c 'jq '` per engine file before and after — the claim is that the three
  verbs take the majority of the 150;
- **the budget's equivalence**, from the suite: every stop-condition case that passed before passes after, with no
  case body changed and the same XML tally.

surface: 3 requirements and 7 scenarios added to 1 delta file, 0 requirement bodies rewritten, 3 new core files,
3 verbs, 0 exit codes changed — counted with
`grep -hc '^#### Scenario:' openspec/changes/the-bounds-spend-and-budget-are-typed/specs/agent-issue-loop/spec.md` and
`grep -h '^### Requirement:' openspec/changes/the-bounds-spend-and-budget-are-typed/specs/agent-issue-loop/spec.md`
