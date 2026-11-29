# A closure the run adopted says so

## Why

**The defect.** An adoption — the run finding a finished branch an earlier attempt left, merging it and starting no
child of its own — is recorded as a plain closure. `adopt_finished_attempt` (`tools/loop/leftovers.sh:66`) calls
`loop_state done` with the branch, the commits, the change, the evidence and the landed sha, and no fact that says who
landed it; `cmd_done` builds `merged:{branch, commits, evidence, sha}` (`tools/loop/state.sh:1101`) with no sibling
field, and its argument list could not carry one — an unknown flag is refused by the parser's `--*` arm.

**Evidence.** Measured 2026-11-24 over one snapshot of `.pi/issue-loop/runs/*.json` (the command is not carried in this
change, and a later snapshot answers the same question with more rows): 7 rows of that snapshot carry `merged.sha`
with `metrics.tokens: null` — `#902`, `#978`, `#900`, `#1005`, `#1006`, `#979`, `#1039`. Each of the 7 notes *contains*
`adopted` in that snapshot, and each *ends* with the leftover file list, because a second account appends its note to
the same record — so the word is prose, not a field, and reading it back out of a sentence is refused.

**Fix.** `adopt_finished_attempt` passes `--adopted yes`; `done` accepts it in the parser
(`tools/loop/state.sh:845`) and refuses any other value before the state is written (`tools/loop/state.sh:985`); the
record carries `adopted:(if $adopted == "" then null else true end)` beside `merged` in the new-record builder
(`tools/loop/state.sh:1101`) **and** in the second-account join (`tools/loop/state.sh:1131`), because that branch
merges only the fields it names and a field it does not merge arrives null. One writer covers both adoption call
sites: `run.sh`'s pre-screen arm and `leftovers.sh`'s own both go through `adopt_finished_attempt`.

**The red case** is `state#anAdoptedClosureIsRecordedAsOne` (`tools/loop/tests/loop-cases.sh:1632`): on the base
commit it fails with `loop: done: unknown argument --adopted`
(`evidence/red-on-base.log`, taken on `f4234e6a`).

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

**Surface**: `tools/loop/state.sh` (the flag, its refusal, the builder and the join), `tools/loop/leftovers.sh` (the
one caller), `tools/loop/tests/loop-cases.sh` (the case and its index row), `tools/loop/layout.tsv` (the file's bound,
raised from 1 788 to 2 258 by the header's own formula, 1 806 × 1.25) and `openspec/specs/agent-issue-loop/spec.md`
(the requirement this change adds).

## What changes

- The state record holds the fact: `adopted: true` for a closure landed from a previous attempt's branch, `null` for
  a closure a child of this run worked, and `null` for a state written before the field existed — one key, three
  shapes, no prose read.
- `--adopted maybe` exits `2` naming the value it takes, with the state file left byte for byte as it was.
- A second account carries the fact in both directions: it sets it on a record that has none, and an account carrying
  nothing keeps what the first record wrote.

## Out of scope

- **No output changes.** The counts, the row and the per-closure figure that read this field are #1065, which cannot
  start before this one lands.
- The mutation records (1064.1–3) and the guideline paragraph that names them are #1068, the parent of this item.
  Nothing of #1068's work is in this delta.
