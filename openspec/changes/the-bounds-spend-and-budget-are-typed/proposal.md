# Fix: the budget decision is one object

- LOOP-ROUTE: guidelines/Backlog.md §7
surface: `tools/loop/state.sh`, `tools/loop/report.sh` and the cases that read them

## Why

**Observed.** `cmd_next` had no decision to read: it asked `jq` for a *sentence*
(`tools/loop/state.sh:383-392`, base commit `361c2c4f`), then decided by testing that sentence against `""`, and it
derived the remaining-time floor a second time in shell arithmetic over the same state (`:403-421`). The five stop
conditions therefore existed only as English, and a caller that wanted to know *which* condition fired — the report,
the tail, an escalation — had to match prose it had just built. The quota hold was decided the same way, by a shell
`case` on an exit status (`:441-454`), and the exit codes 0/3/6 were the only part of the decision that was typed.

**Root cause.** The loop's protocol owner (`tools/loop/core/`) had no verb for the question the run asks between
items — the rule is section 7 of guidelines/Backlog.md, "The protocol's one owner is the core" — so `next` answered it in the
one place the project's rules say the answer may not live: a shell expression that computed the answer and spelled it.

**The red test.** `core#theBudgetDecisionIsOneObject` — one fixture per stop condition and per continue case, run
against the core's `budget` verb. It fails on the base commit because that verb does not exist there:

```
core#theBudgetDecisionIsOneObject|   the core refused to decide the next step: ...
--- core#theBudgetDecisionIsOneObject[0] (exit 1)
FAIL core#theBudgetDecisionIsOneObject
loop-selftest: 1 of 1 cases failed
```

Full transcript: `evidence/red-on-head.log`.

**Owning requirement.** `openspec/specs/agent-issue-loop/spec.md`, "One command starts a budgeted run, with no
dialogue" (the run stops on its own authority); this change adds one requirement beside it, "A decision the run takes
between items is one object", because the shape of the answer — not the set of conditions — is what was missing.

**Owning guideline section.** Section 7 of guidelines/Backlog.md, whose paragraph *The protocol's one owner is the core*
states that a verb answers one JSON document and that the fields a state may carry are named in one place rather than
spelled in a `jq` expression at each call site.

**Surface.** `tools/loop/state.sh` loses 46 lines and gains 22 (one call, no arithmetic — `git diff --numstat`); `tools/loop/core/Budget.java`
is new (240 lines, one verb, four fields); `tools/loop/core/{LoopCore,CaseList}.java` gain the verb and its case row;
`tools/loop/tests/loop-case-index.sh` gains the dispatch arm; `tools/loop/tests/loop-cases.sh` gains the case body
(`tools/look.sh 'cmd_next' --path tools/loop/state.sh` names the one caller this moves).
