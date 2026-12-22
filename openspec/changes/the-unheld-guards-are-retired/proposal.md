# Proposal — the guards the census unholds are retired, and the reason is recorded

## Why

`loop-guards-with-no-open-patron` measures the engine's guards: 210 guard/refusal sites citing 128 distinct issues,
with three counts — whose patron item the tracker has closed, whose refusal no case body carries, and whose comment
cites no issue at all. It stops there and reports the number, because retirements are a decision about behaviour and
the census must not make one.

This change makes the retirements, once that number clears the 10 % threshold its predecessor states. Without it the
engine keeps every rule it ever grew: a guard whose cause was fixed elsewhere reads exactly like a load-bearing one,
and the answer to "can this go?" stays a full suite run.

## What Changes

- **`tools/loop/retired.tsv`** — one row per removed guard: the date, the patron issue, the phrase it enforced, the
  file it stood in, why it went, and the case that was removed or re-pointed. A row missing its issue, its phrase or
  its case SHALL fail the suite, so the table cannot become a list of opinions.
- **The retirement rule**: a guard is retired only when its patron is closed **and** no case body carries its
  refusal's phrase. Every retirement removes or re-points the case that exercised it in the same diff, one owner's
  file per task, so the diff's theme is one owner's rules.
- **A guard whose retirement would need a case's *assertions* changed is not retired here** — it is filed as a
  finding, because that is a behaviour decision and not a cleanup.
- **Scope**: `tools/loop/**` only. No app code, no dependency, no build change, no profile key.
- **Not this change**: the census tool, its three counts and the threshold — `loop-guards-with-no-open-patron`, whose
  number is this change's precondition.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. `agent-issue-loop` gains two requirements, both new: a retirement carries its reason and its case, and a
retirement removes or re-points the case in the same diff. No shipped requirement is replaced — a guard a shipped
requirement demands is out of scope by the rule above.

## Impact

Code:

- `tools/loop/retired.tsv` (new) — the record, with its column rules.
- The five owner files (`run.sh`, `shared.sh`, `child.sh`, `evidence.sh`, `leftovers.sh`) — the guards the census
  unholds, removed one owner per task.
- `tools/loop/tests/loop-cases.sh` — the cases the retired guards owned, removed or re-pointed; plus the two
  `census#` cases that read the record.
- `tools/loop/tests/fixtures/` — a fixture engine holding a guard with a closed patron and no case.

Guidelines and documents:

- `guidelines/BuildGate.md` §2a names the retirement record as the evidence that the engine shrank.
- `guidelines/Backlog.md` §7 states the retirement rule beside the census's three numbers.

Rollback: revert the commit. A retired guard's rule comes back with the revert; the record is a committed table and
no runtime input.

Costs to prove by measurement rather than assume:

- **the shrink**, from the tree: `wc -l` per owner file and the suite's case count, before and after, recorded in the
  change's evidence;
- **the number of retirements**, from `retired.tsv`'s rows, against the census's three counts — a retirement count
  that exceeds the census's says the census and the tree disagree, which is a finding.

surface: 2 requirements and 5 scenarios added to 1 delta file, 0 requirement bodies rewritten, 1 new retirement
table, the guards the census unholds retired in one task per owner — counted with
`grep -hc '^#### Scenario:' openspec/changes/the-unheld-guards-are-retired/specs/agent-issue-loop/spec.md` and
`grep -h '^### Requirement:' openspec/changes/the-unheld-guards-are-retired/specs/agent-issue-loop/spec.md`
