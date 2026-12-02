# Proposal — the agent-command chain is answered once, by the core

## Why

**Observed ✗.** `child_agent_cmd_key` picked a child's command by building up to four candidate keys and taking the
first the profile records. The chain was proved only by five `state#` cases that each start a full run —
`state#agentCommandIsTheOnlyIndirection`, `state#aRolesOwnCommandStartsOnlyThatRolesChild`,
`state#agentCommandRefusesAnEmptyValue`, `state#aRolesChildInheritsTheCommandOfTheRoleItBelongsTo` and
`state#anItemsClassSelectsTheWorkerCommand` (`tools/loop/tests/loop-cases.sh:1326`, `:1364`, `:1398`, `:1418`, `:1530`)
— and this project records no class-refined command at all (`tools/loop/loop.conf:809`), so the class arms of the chain
had no recorded value anywhere.

**Root cause.** The role × class resolution existed only as one shell construction inside `child_agent_cmd_key`
(`tools/loop/child.sh:130`), so the order that decides which model a child runs on was a value no case could read
without starting a whole run.

**Red test.** `core#theAgentCommandChainIsOneAnswer` fails on the base with the chain absent —
`evidence/red-on-base.log` carries `FAIL core#theAgentCommandChainIsOneAnswer`, the core refusing an unknown verb
(1 of 1 cases failed, 2026-12-02T12:26:21Z) — and with the verb in place the same case passes
(`evidence/green-on-change.log`, 2026-12-02T12:26:24Z). The case declares
the files it can reach — `tools/loop/core/ tools/loop/child.sh tools/loop/run.sh tools/loop/loop.conf`
(`tools/loop/tests/loop-cases.sh:3406`).

**Owning requirement.** `agent-issue-loop` — "A child is started on the command its role and its class record"
(`openspec/specs/agent-issue-loop/spec.md`), whose scenario "The chain is answered in one call, in the order it is read"
is the acceptance case this change adds.

**Owning guideline.** `LOOP-ROUTE: guidelines/BacklogTooling.md §11` — "Where an agent runs" is where the
`LOOP_AGENT_CMD_*` table lives, and it now states that the chain those keys are read from is answered by the core in one
call.

## What changes

- `tools/loop/core/AgentCommand.java` (new) — the `agent-command` verb: four candidates in the order they are read, the
  key that fired and `fired` itself, or the project's single command when none of the chain records a value.
- `tools/loop/core/LoopCore.java:66` — one arm and one usage line.
- `tools/loop/core/CaseList.java:42` — the case's one name in the core's own list.
- `tools/loop/core/Bounds.java:160` — `readProfile` opened to the package, so the second verb reads the profile the way
  the first one already did rather than growing a reader of its own.
- `tools/loop/child.sh:129` — the reader keeps the name and the call site it already had, and asks the core for the key
  at `tools/loop/child.sh:134`; the four-key `for` loop it used to build is gone.
- `tools/loop/tests/loop-cases.sh:3405` and `tools/loop/tests/loop-case-index.sh:712` — the case and its row.
- `tools/loop/tests/loop-mutations.sh:840` — record 77.2 re-pointed at `tools/loop/core/AgentCommand.java:185`, the
  hyphen cut it now owns, and `tools/loop/tests/loop-mutations.sh:1691` — record 1133.1 added for the role candidate.
- `tools/loop/tests/cases/mutation.sh:65` — the file-set leg asserts the count it is scoped by rather than the path, so a
  new file that ties the cheapest no longer reds the leg.
- `guidelines/BacklogTooling.md` §11 and the delta this change archives into
  `openspec/specs/agent-issue-loop/spec.md`.

**Surface.** `./tools/look.sh 'child_agent_cmd_key'` → 24 matches in 12 files: 8 in 6 live files — `tools/loop/child.sh`
(3), `tools/loop/core/AgentCommand.java` (1) and one row each in `tools/loop/layout.tsv`, `tools/loop/events.tsv`,
`tools/loop/shared.tsv` and `tools/loop/run.sh` — the other 16 in archived changes. 1 case added, 0 rewritten, 1 case
whose cheapest-file assertion changed, 2 mutation records touched, 0 fixtures.

## Open decisions

None. The owner's recorded decision of 2026-12-02 settles the fork — "bring the tree up to date, re-point the broken
guard, re-gate" — and this round applies it; `design.md` names what it leaves open.
