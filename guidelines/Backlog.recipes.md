# Backlog — procedure and recipes

This is the procedure layer of `guidelines/Backlog.md`: the phases, prompts, commands and transcripts that
section refers to, read against the numbered section the base document carries. An anchor here names a section
number the base document carries; the base document states the rules, this companion the procedure that puts them
into practice. See `guidelines/Backlog.md` §7 for the index of the loop's sub-sections, and §2 and §8 for the
lane; the procedure behind the check registry and the portability boundary is
`guidelines/BacklogTooling.recipes.md`.

## §2 The participants and the flow


```
   PRODUCERS                          THE TRACKER                        CONSUMERS
   ---------                          -----------                        ---------

   a person  ────────────────┐
                             │      +---------------------------+
   a declared check ─────────┼─────>│  one issue per item       │
   (sensors)                 │      │  labels: kind · area ·    │
                             │      │  state · provenance ·     │
   the migrated backlog ─────┘      │  priority                 │
   (one-time import)                +-------------+-------------+
                                                  │
                                    +-------------v-------------+
                                    |  classification +         |   the metadata pass
                                    |  persisted priority       |   (interprets only what moved)
                                    +-------------+-------------+
                                                  │
             +------------------------------------+------------------------------------+
             v                                    v                                    v
   +---------------------+          +-------------------------+          +---------------------+
   | the AGENT LOOP      |          | the HUMAN LANE          |          | a person reading    |
   | closes defect-shaped|          | decisions, conception,  |          | a query: what is    |
   | items unattended    |          | anything needing taste  |          | open, what is next  |
   +---------------------+          +-------------------------+          +---------------------+
```

The three consumers are deliberately separate. The loop is a **budgeted batch**; the human lane is
**interrupt-driven**; a reader's query is neither. They share the tracker and nothing else, which is why a
decision the loop cannot take does not block the loop — it becomes an item in the lane.

The metadata pass runs on a **daily schedule of its own** (`.github/workflows/metadata.yml`), through the
deterministic stand-in `helper/backlog-pass.sh`. The heuristic tables need no provider key, so the schedule
keeps the stored priority and classification from going stale without putting a model credential in a
pipeline. The model-reading half of the pass stays an agent-session job when judgement matters.


## §7a Running one item: the script, the child and the package


One command starts a run; the run's script owns the budget, the working tree, the branch, the labels and the
state; and each item is worked by a fresh agent process with a different process reviewing it.

```
the run's script                          the change child (fresh, per item)      a reviewer (fresh)
  preflight: is the identity allowed?       phase A  the root cause, proven by a     the fixed review
  decision cap: too many open decisions?             case that is RED before the fix    contract, must
  prepare one working tree, once            phase B  the eligibility gate             not be the writer
  per item:                                 phase C  the change, planned
    a branch of its own, off the base       phase D  applied — the session ends at
    the change the item names, copied in              the diff, not at the gate
    select, then authorise by label                   │ LOOP-DIFF-READY
    hand over a prepared package                      ▼
    verify, close, record                   (E)      the diff is read first, by the reviewer beside it
     commit, merge, record                  phase E  the findings applied in one pass,
                                                     the change completed and archived,
                                                     then the gate — one fresh child
                                            phase F  the gate's result and its evidence
                                                     (another fresh child, below)
```

What makes it survivable over a long run: the orchestrator is a **script**, not a session, so it reads no
artifact in full; isolation is **structural** (a fresh process) rather than a discipline a session must
keep; state has exactly **one writer** and is written only between processes; and the run decides an item's
outcome from what it reads itself (I10).

What makes it safe: it works only authorised items (I1, I2); it never writes the authorisation itself; git
is the script's (I8); and the tracker credential is not in the agent's environment (§5).

The diff is read **before** the item's gate, and the gate is a phase of its own (issue #758). Measured on this
loop's archive (`python3 tools/loop-spend.py --json`, 2026-11-03, 227 items, 2 591 Mtok): **1 581 Mtok — 61 % — is
spent after the earlier of the item's first gate and its first focused suite run** (the predicate that reading took
before #1008 split the two), and 117 child sessions ran the gate three times or more. The reviewer is not
what costs that — 7 522 turns at 53.6 k tokens each, against the worker's 84.5 k at 25 654 turns — it is what a
review *triggers*: a finding a reader could have made from the diff alone was paid for by the gate it did not need
and then by the full pass the rework that answered it made, on top of a full gate of its own. So the change child's
session ends at the diff (`LOOP-DIFF-READY`, `tools/loop/prompts/worker.md` and its `{{GATE_STEP}}` section), a fresh
reviewer reads that diff (`prompts/reviewer.md` with the section `prompts/pre-gate-review.md`, whose item 3 — the gate
reality — it records as not yet applicable), and the child that runs the gate (`prompts/worker-gate.md`) applies the
findings in one pass and then runs the item's **one** gate. The round before the gate is **not** a round of
`--max-review-rounds`: it refuses nothing, it never blocks the item, and its report stays in the item's directory; the
round the budget bounds is the one after the gate, which is where a change is judged on its verification as well.
It is also skipped when the input cap `LOOP_REVIEW_INPUT_MAX_BYTES` cut more than half of the whole input the round
would read — the one share the scale line records across every bounded part (issue #969): a share cut past half is a
diff whose middle the round cannot see. The item records the share the cap took and the skip, the
gate child decides the diff itself, and `report.sh` counts the skip as a class of its own on the `review:` line, never
as `undecided`, whose meaning is a round that ran and did not answer.
`--pre-gate-review off` (`LOOP_PRE_GATE_REVIEW_DEFAULT`) keeps the older shape — one child from the diagnosis to the
gate — and is folded to `off` by every run with `--review off`, because a run with no reviewer has none to place in
front of the gate. A change child that runs the gate anyway is read as it always was: the run does not re-run a gate,
and a round before a gate that has already run has nothing to read. The child **grades its own diff first**, against
the review contract's own three predicates — a clause the case that names it does not exercise, a claim in
`design.md`/`tasks.md`/`proposal.md` that the diff contradicts, an artifact the change cites that is not where it
says — because the writer holds the diff before the reviewer does and the finding costs it nothing to make (issue
#812; measured: of the 165 round-1 reports the loop's item archive holds, 103 refuse, and those three classes are
what their 141 blocking findings say).

Before those prose predicates, the same block has the child run the deterministic checks the gate's own scope map
(`tools/loop/gate.sh --plan`) selects for its delta — `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
`tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`, `tools/check-case-names.sh`, and
`driver#noEngineFileExceedsItsBound` for every engine file the diff grows. Each answers in seconds and names its own
repair, against a gate that takes minutes; the pass closes nothing, waives nothing and re-runs no suite (issue
#1433).

The gate is where a gated item's **first** child ends, the child before it writes the change's archive, and the
second one records the gate's result. Measured on the
archive (`python3 tools/loop-spend.py`, 2026-11-02, 213 items / 524 sessions / 30 795 turns): of the 274 sessions
that ran a gate, **1.43 B of their 1.83 B tokens were charged after the first `LOOP-GATE` line** — 13 700 turns at
104 k of context per turn, against 7 868 at 52 k before it — because everything the derivation had put into that
session (Phase A, the plan, the focused rounds, every tool result they injected) is re-read on each turn of the
evidence-and-archive tail. The tail decides none of it: it reads the gate's line, the change's `tasks.md` and the
gate's own failing output, so it is a fresh child charged the project's baseline once (`LOOP-SPEND-BASELINE
tokens=17056`) instead of the first child's context once per turn, and the four facts it needs travel as prompt
values so it re-derives nothing. A mean item is 2.88 Mtok with no review round, 11.81 with one and 19.16 with two,
which is the trend this split is measured against. The case that pins it is `run#childUsageIsRecordedPerItem`: its
fixture's second child starts at 17 056 input tokens, the item's spend is the sum of the two children, and the
largest context recorded is still the first child's. The repair a refusal buys is split the same way
(`worker-tail-round2-prompt.md`), because a rework round that paid the tail in-session would cost what the item did.
The bound this split moved: the turn bound was the **item's** (`LOOP_ITEM_TURNS_MAX`), read over the one event stream
its children share, so a gate child that spent it left the tail none and the item was blocked at the bound without
its commit — the shape the reviewer's rounds already had, and the reason the split's own case asserts a tail of one
turn rather than a long one. Since issue #784 each role carries its own key
(`LOOP_CHILD_TURNS_MAX_WORKER_GATE`, `…_WORKER_TAIL`, `…_REVIEWER`, …), so the tail is bounded by what a tail costs
and neither the gate's work nor the worker's can spend it.

What a child is started with, and what it therefore re-reads. Its system prompt carries **no project context**:
the adapter the configured command names starts it with `--no-context-files`, because a child started in the
project would otherwise take the `AGENTS.md` it discovers there as a `project_context` section — measured on one
item's own stream, 25 624 of the 33 088 characters of system prompt, 77 % of it — and that section is charged on
**every** turn: 9 151 of the 17 235 tokens a turn cost (`python3 tools/loop-spend.py`, issue #661). The routing a
phase genuinely needs is in its own prompt instead (`tools/loop/prompts/worker.md`, `reviewer.md`): the document
map, the recipe for a document's section list (`tools/look.sh '^## ' --path guidelines/<file>.md`) and the call that
prints the one section it lists (`tools/look.sh --section '<regex>' --path guidelines/<file>.md`), and where the
rules, the capabilities and the
change artifacts live. For a tier-B item the package also carries the change the item was filed with, as its
`ITEM_CHANGE` block — the name, the path the run copied it to in the worktree, and the readiness checker's verdict
line for that copy — so the child applies a plan a person wrote instead of planning one (`agent-issue-loop`,
"The package carries the change beside the item's text and its decision"). The flag must not take the policy with it, so **the start directory stays the project** —
that is what resolves this project's tool policy — and the case that pins it is `run#childStartsInTheProjectRoot`,
beside `adapter#theChildIsStartedWithoutContextFiles`, which refuses any word that moves the trust, the prompt or
the tools.

The one tool that was missing, and the call it is answered with instead (issue #796). A child's search has to be a
call that runs: `python3 evidence/ctx-grep-census.py` over this run archive reports `CTX-GREP-CENSUS
items=252 items_failed=125 calls=482 failed=282` — 282 of 482 `ctx_grep` calls answered `zsh:1: command not found:
rg` — although the binary sits in the agent's own directory (`~/.pi/agent/bin`), and the recipe every phase prompt and
every guideline header named for a document's section list, `grep -n '^## '`, is refused by the policy the same
adapter loads. So the child was handed one call it could not make and one tool that does not run. Three things
follow, and each has its case: the adapter prepends the agent's own tool directory to the child's `PATH`
(`adapter#theChildIsStartedWithItsToolDirectoryOnPath`) — the inherited `PATH` is the run's, and a run started from a
context without that directory leaves every worker without `rg`, the binary `ctx_grep` and the agent's own
subprocesses look for, while the wrapper keeps working; `tools/look.sh --path <file>` scopes the one wrapper to one
document, so a section list is one call (`look#aPathScopesTheWalkToIt`); and every phase prompt, `AGENTS.md` and the
guideline headers name that call instead of the shell recipe its own policy refuses
(`prompt#thePhasePromptsCarryTheirOwnRoute`). What this tree cannot fix is where `ctx_grep` resolves `rg`: the shell
it spawns does not carry the caller's `PATH` — the same failure reproduces in an interactive session whose `PATH`
holds the directory — so that half is an upstream report, and the wrapper is why no item depends on it.

The unit inside the most-read of those files (issue #1005). A section list answers "which headings does this
document have", and nothing answered "read that one", so the routed child paged the file instead: over the archive's
47 items (`python3 tools/loop-spend.py`, the item's own model, issue #1005) the nine most-read paths carry 2 224 `sed`
calls and 5.2 M characters — `tools/loop/tests/loop-cases.sh` 519 calls in 34 items, `tools/loop/run.sh` 331,
`openspec/specs/agent-issue-loop/spec.md` 205 — and `sed -> sed` appears in 46 of the 47. So the wrapper prints the
range as well as the walk: `--section '<regex>' --path <file>` prints the one `## ` section the listing showed and its
body, sub-sections included, and `--case <name>` one `case_<name>() {` body of a suite, which is the unit
`tools/loop/tests/*` is organised by (`look#aSectionIsPrintedAndTheOtherSectionsAreNot`,
`look#aCaseIsPrintedByItsName`). Both read a file `--path` already accepted, so there is no new walking rule and no
new bound — a section is cut at `LOOP_TOOL_RESULT_MAX_CHARS` like any other answer, and a name the file does not hold
is exit 1 that names it rather than an empty answer. The gain is calls, not characters: a `## §N` section of
`guidelines/` is 1.3–10.3 kB and can be larger than the chunk it replaces, so the claim is per file — a suite's case
is small and precise, a guideline's section is the unit the routing named anyway.

What it therefore re-reads of its own work, and the one bound on it. A tool result the child asks for enters its
context at its own size and stays there, so every later turn of that session re-reads it: over the archive the
children injected **59.2 M characters** of tool output once and re-read 876.4 M tokens of it — 53 % of the 1.66 B
the archive spent — with a 116.6 k `ctx_read` and a 51.3 k `ctx_shell` at the top (`python3 tools/loop-spend.py`,
issue #660). A result above `LOOP_TOOL_RESULT_MAX_CHARS` is therefore cut to its first `<bound>` characters and
carries one line naming the tool, the size it had, the bound and how to read the rest, and the trim is recorded
beside the child's event stream in the item's directory, where a reader of the item can re-read the range the notice
names. The bound is a rule about the tail and the tail is where the volume is: over that archive `ctx_shell` carried
19.6 M of the 32.0 M characters the children were injected with, at 2.0 k per call, against `ctx_read`'s 9.3 M at
1.5 k (issue #1004), while the median result is 825 characters and its p75 is 2 917, so the bound at 2 000 sits
between the two and the cut reaches from the 75th percentile up. `tools/loop/loop.conf` records **2 000** since
#1004 — the number is that file's and no case carries it as a literal, because the arm that must stay whole is the
one a looser recorded value would break — and not 1 000, which starts cutting the JUnit line and the stack frame
`BuildEvidence.md` §4d attributes a red run with. Gate evidence is not what decides it: a gate log and a suite XML
are held at `GATE_EVIDENCE_BOUND` (4 000 since #1044, lowered from 8 000) by `tools/pi-trim-result.mjs` whatever this
key records, and the class's cut keeps both ends because §4d reads the verdict line and the failed step, so the number
here is the ordinary result's. The 8 000 the key shipped with until #815 was the archive's p90 rounded up, and the
shares that earned it are that 8 000's: nine results in ten handed over byte for byte, and 9.0 % of the archive's
22 901 results above it carrying 14 % of the spend (`LOOP-SPEND-CAP8K`; the probe is
`evidence/result-sizes.py` in the change `2026-10-27-fix-a-tool-result-over-its-bound-is-trimmed`, which is archived
and so is reached by that path only inside the change). The rule is applied where a result passes —
`tools/pi-trim-result.mjs`, loaded by the adapter with every child — and not by asking the child to read less: the
prompt has asked for that since #246, and the archive still records `LOOP-SPEND-READS calls=4798 duplicate=2174` —
45 % of its reads are a second read of a path it already read. `0` disables it, and a ported project that deletes
the adapter owes nothing by it (`adapter#theChildIsStartedWithTheResultBound`,
`trim#aResultAboveTheBoundIsTrimmedAndNamed`).

That bound and the repeat rule both decide what a result puts into the context **when it arrives**, so neither of them
can take one out again: a result a child was handed at turn 3 is still in its transcript at turn 40, and 57 % of the
871 Mtok this archive spent is `toolResults`, 496.9 Mtok of it re-read (`python3 tools/loop-spend.py --json`, issue
#1002). So a third rule drops a result that has stood for `LOOP_TOOL_RESULT_AGE_TURNS` assistant turns or more out of the **request** —
pi's own `context` hook, which is handed a copy of the messages, so the transcript an evidence check reads keeps the
whole text — and replaces it with one line naming the tool, the path it read, its size and the call that reads a range
of it again, the withheld volume landing in the same record as the trim. `tools/loop/loop.conf` records **0**, so the
rule is off in this project: measured 2026-11-24 over two identical 140-turn sessions of the loop's own adapter — one
prompt, one corpus, only the key differing — `0` billed 23 955 fresh input against 3 878 016 cached and moved the
weekly quota 0.07 points, while `60` billed 789 931 against 3 016 832 and moved it 0.49: 7x the quota for the same
work, and 56.6x the fresh input over the turns the bound can first fire at (61+: 13 776 against 779 885), against an
ordinary item that pays more — #984 aged 563 results over 395 calls, 1.4 a call against the probe's 0.6, and ran
56 % fresh. The rule was derived from the token saving alone (over the same streams 40 turns reaches −23 % of the
window and 20 turns −39 %, p50 63 k against 114 k, while 10 turns reaches −48 % at the cost of what a child is still
working from), and that derivation prices a cache hit as free and the drop as a one-off: the bound is a turn count the
session advances every turn, so the prefix is re-established once per request rather than once. `0` is also the arm a
project that records no key is handed, and `trim#aResultOlderThanTheAgeIsStubbedAndNamed` still holds the rule the
engine supports for a project that records a positive number.

The prompt asked for batching too and the archive still paid 1.27 calls per turn (issue #1477): 56 159 of 69 676
tool-calling assistant turns carried one call and 14.3 % two. So the same `context` hook carries a fourth rule over the
same copy of the messages: after `LOOP_BATCH_NUDGE_TURNS` consecutive single-call assistant turns it appends one
`[LOOP-BATCH-NUDGE: <n> single-call turns — batch independent reads/greps/sed into one turn]` line to the request as
one message and writes `LOOP-BATCH-NUDGE: <n> single-call turns` to the trim record beside the child's stream, once per
firing, leaving the transcript unchanged; a turn with two calls breaks the chain and `0`/an absent key leaves every
request as it stands. `tools/loop/loop.conf` records **3**; `tools/pi-child-events.sh` exports it and
`tools/loop/gate.sh` clears it from a gate step's session like the age key. Guard:
`repeat#aThirdSingleCallTurnAddsTheNudge` with mutation `1477.1`.

That count used to be readable only offline, in the archive's own streams (issue #814): the item's record now carries
it, so a report says whether the rule holds without `tools/loop-spend.py` being run first. `state.sh done` counts —
per session, from the stream it already opens — the file reads whose path the **session** had already read
(`metrics.dupReads`), the characters of the repeats' own results (`metrics.dupChars`) and the reads they are a share of
(`metrics.reads`, the same `ctx_read`/`read` pair the offline reader counts). Since #831 it also says what the rule
**withheld**, and the stream cannot: it records the tool's answer, not the one line the context was handed. So
the rule appends `LOOP-TOOL-RESULT-REPEAT: <tool> chars=<n> kept=<k>` to the record the bound already writes beside the
child's stream, and the state reads that file into `metrics.withheld` (`{reads, chars}`, each repeat's own size less the
line that replaced it, floored at zero; `null`, never a zero, for a directory that holds no repeat record). The report
prints all of it: the row's column after the calls-per-turn one as `repeat/total`, the trend's `reads:` line as the
run's rate with the characters in the repeat results, the characters the rule withheld — the record's own figure, which
may exceed those characters, because since #858 the ledger the rule measures a read against is the item's — printed
since #866 as a percentage share of those characters, one decimal, in the same clause, so the two halves of one question
read together and not three clauses apart — and the item
that repeated most, beside the `calls:` line the paragraph below owns — and it does not call the raw volume re-injected,
because since #685 that is a volume the child may never have seen. The repeat is counted per session and not per item,
because a reviewer reading what the worker read is a new conversation rather than a second read of a fact the item
holds, and per path and not per range: the windows a long file is read in are repeats of a path the session already
holds, so that count is what the rule saw and not volume it saved, and a share near zero says there was nothing to
withhold rather than that the rule missed (issue #866). What the item holds is a separate question, and one child process deep was the wrong answer (issue #858): the
hook kept its ledger in a `Map` that lives as long as the process, so an item split at its gate started its gate child
on an empty ledger and every path the worker read came back whole — over the run of 2026-11-11T11:37:08Z (the record
`.pi/issue-loop/runs/2026-11-11T11:37:08Z.json`) the rule withheld 1 370 of the 486 700 characters the items' repeat
results carried, 0.3 %; the two items that read most were #848 (31 of 83 reads) and #849 (27 of 77). So the ledger is the
**item's**: the adapter names one file beside the item's event stream
(`LOOP_TOOL_RESULT_LEDGER`), every child of the item reads it at its first read and writes back what it read, and the
line a repeat is replaced by names the session that read the path — `LOOP_CHILD_SESSION`, the name of the prompt the
run handed that child — because "this session" is false for every child after the first. A ledger line carries
`sha`, turn, size and session ahead of the path, and a line of the older four-column shape is dropped rather than
misread, so a stale entry costs one read and never a stale one. The read after the session's own edit is the one
repeat a content test cannot answer with its notice — the child is checking what its edit did, so withholding it costs
a turn or a wrong edit — and that branch used to hand the read over whole: 604 of 1 281 file reads over the run behind
issue #886 (47 %) were a second read of a path the session already held, their results carrying 2 838 881 characters
against 200 379 withheld. It is now the file's head at `VERIFICATION_READ_BOUND` (2 000 characters, a size the
archive's median result, 825, fits inside) and one line `[LOOP-REPEAT-EDIT: <path> changed since turn <n>; …]` naming
the edit, the size the file now has, the turn the item read it at and the call that reads the rest
(`verificationResult`) — because the edit a session makes is small and the file it lands in is not. What the cut
withheld is the same `LOOP-TOOL-RESULT-REPEAT: <tool> chars=<n> kept=<k>` line, so `withheld` counts it and no reader
has to guess; a text that fits the bound, and the class the 8 000-bound exempts — a gate log, a suite XML, which §4d
reads whole for the `timestamp` order a red run is attributed in — are handed over as they stand. The two figures are therefore not one number's halves:
a repeat across two children is in `withheld` and in no `dupReads`. The figure is a **warning, never a stop**: it bounds
nothing and no outcome reads it — and an item whose stream
measured no read records `null`, which the row and the trend print as `-` with their own reasons (a record that
predates the field is told apart from one that met a run of items which opened no file).
`report#anItemRecordsItsRepeatReads` and `repeat#aRepeatIsRecordedAsWhatItWithheld` are the cases of the count and the
record, `repeat#anItemsLedgerSpansItsChildren`, `repeat#theHookWritesTheItemsLedger` and
`adapter#theChildIsStartedWithTheItemsLedger` of the item's ledger, `repeat#aVerificationReadIsBoundedNotHandedOverWhole`
of the bound the read after an edit is held to, and mutation records `96.1`–`96.3`, `858.1`–`858.6` and `886.1`
are what prove they notice each half go.

The rule the prompt stated is a measured bound with a refusal arm since #925, because the prompt lost: over the run
behind that issue 2 167 of its 2 987 reads were a second read of a path the item already had (72.5 %), and #872 alone
read four paths 283 to 295 times each across 226 turns. So `tools/pi-trim-result.mjs` keeps the tally of the paths
**this child** was handed — a second `Map`, never the item's ledger, because "this child already held the text" and "the
item holds this content" are two questions — and a second read is always counted: it appends
`LOOP-TOOL-RESULT-REPEAT-READ: <tool> turn=<n> arm=<arm>` to the record beside the child's stream, and `state.sh` reads
that file into `metrics.repeatReads`, which the report prints in the `reads:` line beside `dupReads` and never as the same
figure: `dupReads` counts a repeat one **session** had and `repeatReads` one a **child** was handed, so they differ where
a child other than the first reads a path. The arm is `LOOP_REPEAT_READ` in the configuration's project block, read by
the adapter and never sourced (D16): `refuse`, the recorded value since #976, answers it with
`[LOOP-REPEAT-READ: <path> … lines:1-N (size characters) … ctx_read mode="lines:1-N"]` and no text at all — the
range and size being what the child was actually handed, after the bound cut it, and not the raw file's (issue
#1478) — while
`measure` serves the read and counts it, and a word the rule does not declare — or none — is `measure`, so a
configuration nobody wrote cannot break a child. A read of
a path the child was **never handed**, the item's ledger having withheld it, or a ranged read
(`ctx_read mode="lines:N-M"`) of lines the child does not hold, is served under either arm, because a refusal naming
lines the child does not hold would send it to read what it cannot. `repeat#aRangedReadOfUndeliveredLinesIsServed`
proves the delivered notice and the served range, with mutation records `1478.1`–`1478.2`. The figure keeps the report's two
kinds of dash apart the way `dupReads` does: a record that was read and holds no second read is `0`, and a state written
before the field existed has no key. `repeat#aRepeatReadIsCountedAndTheRefusalArmWithholdsIt` drives both arms through
the hook, the only place two reads meet one process, `adapter#theChildIsStartedWithTheRepeatReadArm` the export and its
fallback, and `report#theRuleRecordsTheSecondReadsItCounted` the figure, the zero and the missing key; mutation records
`925.1`–`925.11` are their falsification.

The arm bounds what a repeat is answered **with**, and nothing bounded how often one path may be asked (issue #989).
`#943` read `.pi/issue-loop/items/943/gate.log` **2 372 times in 245 turns** and was ended at `LOOP_ITEM_CONTEXT_MAX`
with that one path as the cause — 65 % of the run's duplicate reads — because the characters the rule withheld were paid
for again as turns. So the extension counts every repeat of a path on the child's own tally and, past
`LOOP_REPEAT_READ_REFUSALS` (the same project block, read by the adapter, never sourced, `0` for off), answers the read
`refused` **whatever arm the run records**: the same `[LOOP-REPEAT-READ: …]` line, extended with how many times the child
has asked and the turn the result it may quote instead came in at. No new outcome and no new verdict — an item's grading
does not move. The recorded value is 3: a full delivery plus the verification read a child's own edit earns and the range
a notice sends it to, where `#872`'s four paths at 283 to 295 reads each across 226 turns are the loop it exists to stop.
`adapter#aPathIsRefusedAfterItsRepeatBound` drives the export, the bound and a second path left unrefused, and mutation
record `989.1` rewrites the value to `0` to prove the case notices.

The bound's other half, which a prompt states and the trimmer cannot (issue #818). The read tool caps one result at
~2 000 lines / 50 kB (`docs/2026-11-07-reviewer-model-analysis.md:47`), so a large diff must be paged, and a round
that does not page grades its head: over one 891 687 B diff the probe's seven children answered the diff's own last
line byte-exact once (`docs/2026-11-07-reviewer-model-analysis.md:55`, column `C1/C3/C6`). Every phase prompt therefore names the recorded bound, the marker a
cut result carries (`[LOOP-TRIMMED: … read the rest in ranges …]`), the call and arguments that page the rest until
the last line, and the rule that only a window that arrived whole may be quoted —
`prompt#thePhasePromptsCarryTheirOwnRoute` renders the four skeletons and fails when one of them is missing, and
mutation record `258.1` stops the sentence in the reviewer's prompt to prove the case notices.

What it does **not** claim: the project's own tree is not the child's, so a difference between the two readings of
it taken around a child is recorded and not turned into a verdict. The transcript gains one line naming what
changed — the differing status entries and any process whose working directory is inside the project but outside
the worktree — the item keeps the outcome its work earned, and a review round that ran during a difference stands.
Nothing of that difference is left standing in the tree (issue #1098): the record is written first, then every path
the project tree's two readings name is taken back before the round ends — a tracked path restored with
`git checkout --`, an untracked one deleted. The kept patch is the round's record beside the item and not evidence
of a write in the project tree (issue #1495): a path only the patch names belongs to the worktree and is left where
it stands. A path the project ignores (`git check-ignore`) is the operator's and is left standing too (issue #1496):
the two readings never carry an ignored path, so one the restore is handed is not a write the round made — the
round's own gitignored write is carried by its kept patch (#1099) — and the untracked arm must not delete it. Every
path the round wrote is removed, placed or not, because the writes this was measured on all read `attributed=none`: a worker's own
shell in the project is deliberately unplaced, so a removal limited to placed differences would remove none of them.
Two paths are left where they stand and named on the transcript instead — the run's own state directory, which this
process wrote, and a path the run's own start found dirty, which `checkout --` would discard with the caller's own
edit (issue #988). A path the run's own start found *clean* is not the caller's at all — this run is its only writer —
so every round that meets it takes it back, and a round that cannot put it back names it under
`LOOP-OUTSIDE-WRITE-KEPT:` rather than letting the first round that failed make it the caller's for the rest of the
run (issue #1511, measured 2026-12-25: 27 items cut at their landing over ` M openspec/specs/agent-issue-loop/spec.md`).
What the reading still shows after the removal is named rather than assumed clean, because
the next round's start-time check reads the same tree and refuses on it.
The `LOOP-OUTSIDE-WRITE-RESTORED:` reading carries only the paths the round's own restore put back — the checkout's
exit status deciding each one — so a path it could not take back is named by the `LOOP-OUTSIDE-WRITE-KEPT:` reading
alone, and the printer says nothing it did not do (issue #1142).
Measured 2026-10-23 (#274, #276, #285): 5 of 139 items across four runs were blocked by that comparison, and in
the three cases of that day the child had written nothing there — every write target in the three transcripts lay
under `.pi/worktrees/loop/` or the item's evidence directory. The comparison measures a tree the run itself
rewrites (every landing fast-forwards the base in the project tree) and that a peer session writes too, so two
readings of it are not evidence about one child. `--strict-outside-write yes`
(`LOOP_STRICT_OUTSIDE_WRITE_DEFAULT`, default `no`) restores the verdict for a tree that is exclusive: the
worker's item is blocked, the round-2 worker's item is blocked, and a review round that ran during a difference
is discarded. A difference the run **can** place decides in both modes, and placing one means this: the heartbeat
beside every child reads the project's tree **once per whole second of that child's life until the first difference
is recorded**, on a cadence of its own and not on the reporting one — `LOOP_PROGRESS_SECONDS` says how often a person
is told, and an interval configured for reading progress is not a resolution for evidence (issue #673: the reading
is the only one that can place a transient write, the case that pins it had to lower the reporting interval to 1 s to
be answered, and under that interval a reading delayed past the writer's 2 s life records the item `done` — the flake
the issue reports as 1 run in 3) — and, at that first difference, marks the processes of the child's own process
tree — its process group, or anything descended from it, however it left that group — that **left the worktree**: a
process whose working directory is inside the project and outside the worktree while the tree it came from works in
the worktree. The child itself and the shells the run starts it through are excluded, because
`run_child` starts them in the project and they stand there for the whole item: measured 2026-10-24 (issue #288),
marking that chain turned a peer's write into `blocked` for an item whose work was never touched. What the narrow
rule therefore cannot place is recorded, and the item keeps the outcome its work earned: a shell **below** the
child whose working directory never left the project — the worker's own shell, since `run_child` starts the child
there — and a process that joined the child's group whose parent chain has since died, the ancestor walk ending at
the dead parent (#704). The first shape is pinned by `run#theWorkersOwnShellWriteIsRecordedAndNotPlaced`, which
stages it through the fixture's own hook and not through the action shell, whose `cd` into the worktree is a cwd no
real child has. The reading asks `pgrep` for that tree, the run's only procps dependency since
`pid_in_child_tree`'s `ps` call went with the wide rule, and both of its calls swallow their stderr: a host without
procps answers nothing, so the walk would name only the child, every difference would be recorded and none placed,
and no line would say so. The run therefore refuses such a host at its own header, before a worktree, a branch or a
child exists, and the **suite** refuses it too — a run started by hand on such a host would otherwise record every
difference and place none, and say nothing (#703).
The child's own tree is read **before** the list of everyone else standing in the project, because that
list is one `find /proc -maxdepth 2 -name cwd -lname …` pass over `/proc` and not a `readlink` for every process
on the host — 163–428 ms for 821–966 of them at a pool of forty (issue #950) — and the sweep is the expensive
half: a reading whose sweep ends after the writer has gone records the moment it ended instead of the
difference, so the order #288 fixed still holds. Two sweeps were what the placement was built on, and
the second one listed none of the nine pids the first had listed 1.1 s earlier, so nothing was ever placed. A
writer is gone when the transcript is written, so a reading taken afterwards attributes nothing: measured
2026-10-23 while adding it, the exit-time sweep found no process for a child's one-shot write and the case built on
it failed with `expected 'blocked', got 'done'`.
The landing rule is the same rule, not an exception to it (issue #862): the reading the run took travels with the
merge call, a difference it placed in no process of its own is recorded with its paths and merged over, and the two
merges refuse only a difference the run placed, or one no reading covers — the guard is about which tree may be
merged onto, and a difference nobody can place is not evidence about the item's work.

A placement is **recorded where it is read**: the step is recorded beside the reading that took it, in the branch
that runs before the gate, and no pre-gate reviewer, gate child or tail is started for it, because a gate result
about a change standing in a tree the run cannot vouch for is not evidence (#800 — the six items of 2026-10-20 to
2026-10-23 each paid a whole item *and* the gate the worker runs itself (`prompts/gate-own.md`) for that reading).
The item's `blocked` result and the reason for
that shape are written by the outcome block, from the same reading.

And a child has one place beside its change to write. Every child is started in the project's own tree, so a write
with a **relative path** lands in the tree the landing step needs clean and `write beside the change` was the only
path a child had; the item's own directory therefore carries a scratch directory — `<item dir>/scratch`, created
before the prompt that names it is rendered and named beside the change root in each of the three prompts — and a
file written there is no difference in the project's tree, because the run's own evidence directory is not one
either (#800).

## §7b What an item costs, and the bounds on it


What an item costs, and the floor it is refused by. Measured over the loop's runs: an archived change 40–65 min
(gate 5–7 min, review 5–10, archive 5, and #138 took 65 because it needed a second review round), a gated-out skip
10–15 min **with** the cheap-first rule and 20–25 without, a cold loop worktree's first build 11 min (a single test
class is 1–3 min after that), a forced both-flavor gate 4m42s–6m41s — and that run overwrites the previous run's
XML evidence, which is why a cited XML is copied into the change's `evidence/` and why `end-item` copies the gate's
own tally and log there as well — and one item 100 min
(2026-10-19, #126: a worker phase of 83 min plus three review rounds, the item the constant floor could not pay
for). The floor `state.sh next` refuses by is therefore not a constant: the **cheapest** of the run's own finished
wall times × 1.5, rounded up — 1.5 being the spread the numbers above already show (65/45 inside the change range,
100/65 for the #126 item). The cheapest item is the one the run has proof it can pay: a run of typical items gets a
floor just above their cheapest, a run of 10-15 min skips gets 15-25 min instead of the 65-minute constant that
stopped it up to ~50 min before its deadline (issue #674), and one expensive item among cheap ones cannot raise the
floor the way a median would — the median of [600 s, 3600 s, 3600 s] is 60 min and derives 90, its cheapest is 10
and derives 15. `LOOP_ITEM_FLOOR_MINUTES` (65 min) is the whole floor only for a run with no measurement, and then
it holds what one item's gate owes (issue #663). The cost is named with the measurement: a cheap history admits a
gated item into the tail, the run's own deadline cuts that item, and it is left for the next run — bounded at one
item per run, because the deadline ends that child and the run stops right after it. The work it left is kept as
the leftover patch, the item's state names that patch and the report prints the recovery, and the cut item is not
escalated as a decision: the clock that ended it is the run's budget, not a finding about the item (issue #674).
It is recorded `cut` there as well, for the reason the review round's own cut is (§7e, issue #785), and it carries
`bound` and the key it is recorded in — every arm the run's own bound ends does, a review round as much as the
item's own child (the run's item #898).
That holds for every child the item starts — the worker, the rework worker of a refusing round, and the reviewer
of a review round (the round-1 review of #674 found the reviewer's `LOOP-DEADLINE` line written by `run_child` and
read by nobody, so a cut round bought a rework worker for a change nobody refused) — and the run takes
no second pass over the queue once the deadline has ended one: the pass would re-exclude the item whose branch the
cut run had just made, and the report's decision list would name a decision for the item the clock cut.

The pre-screen's own start is part of that cost, and it is one read now: measured 2026-12-26, the same live backlog
screened in one tree took 344 s with a per-candidate read and 148 s with one read of the whole backlog, and the two
queues were byte-identical (issue #1281).

The clock is not the only budget an item spends. Measured 2026-10-19 (issue #209) on one host: #126's gate found
194 MB free RAM and 18 GB of swap and spent 30 min inside `:app:kspMobileDebugUnitTestKotlin`, the same 5 680
tests took 3m47s on the same tree when the machine was quiet, and a `free` taken during another run read 467 MB
free / 2 499 MB available with 13 915 MB of 37 887 MB swap used — Firefox 7 600 MB, three VS Code language-server
JVMs 2 282 MB, Gradle/Kotlin daemons 1 625 MB, `cpptools` 407 MB, the loop's own children 649 MB. The loop was the
smallest consumer and the one that failed, and its `wallSeconds` measured the desktop session. The run therefore
reads `MemAvailable` (the file `LOOP_MEMINFO_PATH` names, `/proc/meminfo` here) before an item's first child and
compares it with `LOOP_MIN_FREE_MIB` (1024 MiB): below the floor the item is recorded `blocked` with the
measurement and the run stops, because a shorter `wallSeconds` on a starved host is not a cheaper item.
`MemAvailable`, not `MemFree`, is the number: on the host this was measured, `free` read 8 383 MiB free against
11 505 MiB available at the same moment, so `MemFree` would refuse a host that can pay.

The third budget an item is charged against is neither the host's nor the run's: the **provider's quota**, which
the run cannot see in its own state and which used to reach it only as refused children — refusals the streak then
read as a prediction about the next item (measured 2026-11-05/06: eight of twelve runs stopped on the pair with
55–90 % of their budget unused). Measured 2026-11-08T16:50Z, the balance endpoint answered the owner's short window
at 100 % remaining (resetting 20:00Z) against the weekly window at **0 %** (resetting the next midnight): a run
started in that state can work nothing, and it cannot tell that from a tracker or a gate that refuses. So
`state.sh next` asks the project's recorded command (`LOOP_QUOTA_CMD`, empty for a project with no such reading)
between two items, and when it holds, the run **pauses**: exit 6, the reader's own reason and the instant the wait
clears, a sleep, and the same question again. **The reader belongs to one provider**, so the check is switchable for
one run — `./tools/loop/run.sh --no-quota`, or `LOOP_QUOTA_CMD= …` in the environment, which the key's fill-if-unset
expansion lets win over the file — and the run's header records what it armed: `quota=loop-quota.sh`, or `quota=off`
for a run that must not be held by another provider's window. The engine cannot make that pairing for you: which
provider a project's agents use is a project value, and no script under `tools/loop/` may name one (D1). A pause is
not work, so `state.sh hold` moves the run's deadline with
it — without that a window returning in six hours would be waited for past the deadline, and the run would wake,
read `deadline passed` and end — and the wait is kept in `run.holds[]`, so a run that took nine hours over three
items can say how much of that was waiting. The reader is the project's (`tools/loop-quota.sh`, outside the engine
because a URL, a provider and a percentage are project values): it compares the balance against a floor per window
(5 % of each — the short one's was 15 % until `07c3612c`, `evidence/session-floor-history-r2.txt`) and against a
pacing line drawn from the fraction of the week elapsed less a 5 % reserve, so the line ends at 95 % burned, which
is exactly the weekly floor's 5 % remaining, so no weekly point is unreachable by construction (issue #878). Falsified
by a profile whose reserve and weekly floor are not the same number — `loop.conf` holds them apart, so moving one and
not the other breaks the pairing, and `quota#theRecordedValuesAreTheOnesTheseCasesAssume` reads both. A window is a
rate over its period, not a pot — a run that spends the week flat out on day one buys nothing for the six days after
it — and the reserve is every *other* consumer's share of the same
quota. Two answers are not a hold: a command that fails is a check that cannot be made, which is not a refusal, and
a project that records no command asks nothing at all. What an item costs *in percent* is not known when it starts,
so an item that overshoots the pacing line lengthens the next wait instead of leaving a window exhausted mid-item.
The wait is not work in the report either: `report.sh` subtracts the recorded waits from its `spent` figure and names
them (`· paused 60 min in 1 wait(s)`), so a paused run reports the work it did and a budget left that is not
negative. The change that added it is `loop-pauses-on-a-spent-quota`, and its records are `quota-hold.1`–`.8` in
`tools/loop/tests/loop-mutations.sh`.

What the gate and the pre-screen are worth, measured on the first run (2026-10-09): 12 candidates, 3 archived, 9
gated out; a second pass over all 31 `class: bug` entries → `eligible: none`; a later run 0 closed, 32 skipped. All
3 archived changes had a red-on-HEAD case (e.g. `42.67 dp < 48 dp`); review took 4 rounds and both FAILs were
about claims and pointers, never the fix; condition 3 rejected 5 of the 9 gated candidates (an owner decision,
unspecified semantics, competing fixes); each of the 3 archived changes touched **one** production file; the gate
read `mobile 1752/0 · automotive 1752/0 · 20 executed · FROM-CACHE 0`. Without the pre-screen 5 of 8 candidates
were ineligible, each rejection taking ~10 min with a citation against a ~40 min analysis. The skip verdicts of
that second pass were `needs-device 8 · needs-decision 7 · in-flight 7 · refuted 4 · too-wide 2 · stale 2 ·
unspecifiable 1 · needs-diagnosis 1` — **not one** died on the item's class, which is why the class is a ranking
input and not a gate. The rank's first key is the priority band the profile's `bands.edges` declares; the category
ladder (`firstCategories`, with `firstCategoryClasses` leading and their other classes mixed in every
`firstCategoryEvery` item) and the class order break ties inside a band, and the issue number is last. An item
carrying no band sorts after the scored items and records `band: null`.

**One label overrides that order, and it is the only per-item lever the queue has.** An item carrying the profile's
`roles.nextUpAgent` value (`agent/next-up` here, written by a person through `update.sh --label`) leads the queue above
every band: the pinned items take the first ranks in the class order and issue-number order every other stream keeps,
and everything else keeps its own relative order behind them. It is a rank exactly as the category key is — a pinned item that is on
hold or whose author is not authorised is excluded as it would be without the label — and a project that declares the
key empty pins nothing. Measured 2026-11-07: a harness improvement pinned this way led a six-item backlog at rank 1,
where the interval would have placed it last (`prescreen#aPinnedItemLeadsTheQueue`). The capability is
`loop-queue-pin`.

The rank's branch question costs one read per pass, not one per candidate (issue #1578): `begun_branch_of` ran a
`git for-each-ref` for every candidate the rank orders, so a pass over 81 offers spawned on the order of 160
subprocesses beside the `worktree.sh branch-state` each candidate owed, and `previous_attempt_branch_of` re-read the
same namespace a second time. The namespace is now read once per pass and both branch questions answer from that one
read. Measured 2026-12-21 (`prescreen#theBegunRankCostsOneReadPerCandidate`).

The state a run replaces, and what a kept tree keeps. `.pi/issue-loop/run.json` is the run's only record, and
`state.sh init` writes over it — so it copies the file it replaces to `runs/<run.startedAt>.json` beside it
(`LOOP_RUNS_DIR` moves that directory) and announces on stderr, without refusing, when the state it replaces never
recorded a stop reason. Measured 2026-10-20: a later 30-minute run re-initialised the file, and the 100-item /
480-minute run under review had to be reconstructed from the console transcript and `.pi/issue-loop/items/*`. Such
a run is reported with `tools/loop/report.sh --state .pi/issue-loop/runs/<startedAt>.json`, and a state whose
window closed without a stop reads `budget left unknown: these numbers belong to another run …` rather than a
negative budget (issue #207). Keeping the worktree is a decision about the *checkout* — the next run inherits the
repository, the submodule and the git state and skips the measured 11-minute cold build — and not about the build
output: no item reads it, every build regenerates it, and it is the largest thing on the developer host's disk.
Measured 2026-10-20 (issue #210), on a root filesystem at 88 % (391 GB of 471 GB): the kept loop worktree 3.2 GB,
of which one module's build output 1.9 GB, and `loop-selftest.*` scratch trees of killed suites 90 MB across four
trees. `tools/loop/loop-clean.sh` reports what is left, `--apply` removes it, and the command is safe to repeat.

What bounds it: the budget is consulted between items, so the run also bounds **one child** by its own
recorded wall-clock — the larger of a floor (`LOOP_CHILD_MAX_SECONDS`, default 45 min) and what one item's gate
owes (`LOOP_ITEM_GATE_SECONDS`, 65 min here, and left out by a project with no gate). The bound follows the gate
because one constant for every item is smaller than an item that owes two gate rounds: measured 2026-10-26, a
`tools/loop/**` item spent 957 s on a red round, 233 s on one focused falsification suite, 972 s on a green round
and 542 s on reading, edit, evidence, archive and report — 2 704 s against the 2 700 s the constant allowed — and
its child was ended 8 s after the green `gate-summary.xml` was written; #664 and #666 ended the same way (issue
#663). The floor `next` refuses an item below is the same measurement: `LOOP_ITEM_FLOOR_MINUTES` is 65 min, so a run
with no history that starts an item with the floor's minutes left can also finish its gate and the phases beside it.
Once a run has measured an item, the floor follows the cheapest measured one (issue #674), and a gated item started
in that tail is ended at the run's deadline with its tree uncommitted and its work kept as a patch — recorded
`blocked`, named by its state and the report, and left for the next run rather than escalated as a decision. A
child that outlasts the cap is ended together with
everything it started — a gate leaves daemons and test workers behind, and those are the memory the next item
needs — its transcript gains one machine-readable line (`LOOP-TIMEOUT: the child exceeded <n> s`), and the item
is recorded `blocked` with that transcript rather than spending the run's clock. "Everything it started" is
more than the child's process group: a descendant that gave itself its own session (`setsid`) is in no group
the cap signals, so the run also ends every process still working in the change root — the test
`loop_pids_under` owns — and names each one in the transcript (`LOOP-ENDED: ended <pid> — its working directory
is inside <tree>`). Measured 2026-10-22: the mutation harness a child had started kept mutating and restoring
the worktree for seven minutes after the run had recorded the child as ended, and its last restore is what
left that tree dirty for the next run (#272). What such a child leaves is **not committed**: at the moment the cap
fires the tree holds whatever the child was doing, so a commit of it asserts work the child never claimed — the
run reads the child's status before it commits, skips `end-item`, and the branch stays where it stood (at the base,
when the item's own worker is the one the cap ended), the tree kept exactly as the child left it (nothing is
discarded without `--reset-worktree`). The same reading covers the commit a run does make (issue #1264):
`end-item` returns a status and one line, and a status other than 0 — a `pre-commit` hook the project owns refusing
the commit — is named in the run's step and in the item's note with the head the tree stands at and the base it
never moved from, and the arm that follows reads that tree as uncommitted and keeps it as the child left it. A
refused commit and a tree nothing was written to are the same HEAD and not the same fact: only the status tells
them apart, so a run that discards it escalates the item for an empty tree while its work stands staged. The rule
covers both commits a run makes for an item: the item's worker, and
the rework worker a refusing review round starts, whose round blocked the item instead of committing what it left
(the round-1 review of #271 found that second site unguarded, hours after the rule was written as if it were
universal). Measured 2026-10-22: the worker of
#262 was ended at 23:48 with mutation 19.2 applied to `tools/loop/run.sh`, the run committed that tree 18 s later,
and `if false; then` in place of the corrective-round test stayed on `origin/fix/issue-262-…` until a person
amended it by hand at 05:05 (#271). Measured 2026-10-19: an item's
worker phase ran 83 minutes inside a single wait, and the deadline, read only at the top of the loop, never
fired (#203).

…and the wait that ends on the child's own record reads **one condition that is not a bound** (issue #795): the
record is written by the run's own subshell, so a `kill -0` on that pid is the only reading that tells a child still
working from a child whose writer was killed before it wrote one. It is taken only while the record is absent, and used
only to end the wait — this poll never `wait`s on the pid, which is the shape #227 measured (a poll that believed a
child gone and then blocked for ever behind a `wait`). Measured 2026-11-06: the run started at 06:27:14Z was
reparented to `systemd --user` when the session that owned it died, and it sat in that poll 17 minutes into a
600-minute budget with its lock still held and item #793 still `agent/in-progress`; the cap would have ended the wait
at 45 minutes, an item ended at a bound for a dead child and a lock that would have refused every run after it. The transcript
names what happened (`LOOP-TIMEOUT: the child's writer (pid <n>) vanished before it wrote its completion record`), the
item is recorded `cut` with `bound` as its mechanism (issues #786, #790), and a child that is merely slow is waited for
exactly as it was.

A second bound is **not a clock** (issues #686, #784): `LOOP_CHILD_TURNS_MAX_<ROLE>` (the six values
`tools/loop/loop.conf` records, each beside the measurement that set it in the table below; `0` or absent = no bound)
ends a child that has spent **its own role's** turns, read from the item's event stream — one `turn_end` per turn,
which the adapter already writes — minus the count standing when that child started, and checked in the same whole
second as the two clocks, so the wait costs one `grep` per second and not one per look. That stream is **bounded**
now (issue #802): `LOOP_CHILD_EVENTS_MAX_BYTES` (16 MiB on this project) is the size past which `tools/pi-child-events.sh`
rotates it and writes a `stream_rotation` record first — the lines, the bytes and a cumulative `dropped_turn_ends` —
because the file grew for the item's whole life and was re-read whole by this bound every second. Measured 2026-11-06
over this archive (`evidence/archive-census.py` in the change `fix-an-item-stream-is-bounded-and-reported`): 254
streams held **3 483 MiB**, p50 11.84 MiB, p90 29.88 MiB, one 63.47 MiB, and a 16 MiB bound leaves 2 573 MiB — above
the median item's whole history, so an ordinary item is not rotated at all.

What a rotation drops is the deltas, not the oldest lines (issue #840). Dropping by line position took the records
`state.sh`'s `child_usage_json` sums an item's `turns`, `tokens`, `phases`, `gateRepeat`, `roles` and `afterGate` from:
in the run started 2026-11-09T21:42:41Z nine of fifteen item streams rotated and dropped **1 697 `turn_end` records
against the 1 372 turns the state recorded**, so an item's cost was a lower bound printed as a measurement. The bulk
of a stream is streamed deltas — in `items/833/events.jsonl` 16 662 of ~17 400 surviving lines are `message_update`
(4 741 310 of 8 565 562 bytes, 55 %), `tool_execution_update` another 255 184 B — so the pass drops `message_update` and
`tool_execution_update`, keeps every record line, and the oldest-half cut runs only on a stream still over the bound
afterwards. `message_update` is dropped only when every `turn_end` of that stream carries `message.usage`, the object
its last update ended on (747 of 747 turns over six archived streams, 746 byte-identical to the last update and the
747th with no update at all); a provider that reports usage on the updates alone keeps them. `state.sh`'s `turns`
falls back to that `message.usage`, so the spend of a rotated stream is the spend of the stream it was cut from — on a
copy of `items/833/events.jsonl` at a 4 MiB bound, 8 593 950 B → 3 590 953 B with all 90 `turn_end` records kept,
where the line-position cut kept 57. The count adds what the record says was dropped to what the stream still holds,
so a rotation cannot fall a child's count back to zero. A stream the delta pass cannot bring under the bound — its
records alone outgrow it — is a lower bound still (issue #841), recorded as one rather than silently. It exists
because the clock
is the wrong unit for a child that keeps re-reading: cache re-read is **97 %** of what a loop child is charged, so a
turn and not an edit is what a child spends, and on 2026-10-28 the 35 items past 250 turns held **878 of 1 982 Mtok
(44 %)** of the archive's spend at 25.07 Mtok each against 1.23 for the 20–50 band. A child that has spent its turns
is a runaway and not a slower convergence: it is ended the way the cap ends it, its transcript gains `LOOP-TIMEOUT:
the child reached the recorded turn bound of <n> turns (<KEY> for the <role> role)`, and the item is recorded
`cut` with that count and `bound` as its mechanism (issues #786, #790). The run's header prints every role's figure
on one `child-turns-max=` token, in the order its `agent-roles=` names them, so the bound a `LOOP-TIMEOUT` line
applies is one the header already carried: the token listed five roles while six keys existed, and the rework round —
the role added after the token was written — could be ended at a bound the run's own header never printed
(issue #842). A bound a run cannot be audited for is not a recorded bound.

A third bound bounds the **input** and not the reading of it (issue #924). `LOOP_REVIEW_INPUT_MAX_BYTES` (32 000 in
`tools/loop/loop.conf`, `0` or absent = no bound) caps each part one review round is handed — the diff
`{{DIFF_PATH}}` names, the round-before-the-gate report (none before the gate has run), and an inventory of the
change's own files — and a part over
the cap is handed as its head, cut at a line boundary and marked `[LOOP-CUT: …]`. Everything the cut left out is named
by path and line range in `<round>.cut.md`, which the round's prompt names so a `BLOCKING:` finding may still point at
a range the head did not carry; the figures travel into the prompt and into the item's record
(`state.sh done --review-input`), where the report prints them on `what the bound cut from a round's input:`. A round
whose parts are all under the cap writes nothing and its prompt is byte for byte the one the key found. It
exists because the turn bound answers the wrong question: measured over the eight rounds of the run the item records,
the reviewer spent **46.1 M tokens — 22.5 % of the run's 204.7 M — 5.8 M a round** for the six that reported, and two
rounds ended with no verdict at all, one at `LOOP_ITEM_CONTEXT_MAX_REVIEWER` (#883, 250 418) and one at
`LOOP_CHILD_TURNS_MAX_REVIEWER` (#898, whose diff was 262 411 B). The value is read off the rounds that reported:
#915's 20 kB diff passed in 5.1 M, #883's 45 kB did not, and 32 000 B is about 8 000 tokens a part at 4 B a token, so
one bounded round is about 24 000 tokens rather than a paging session. `LOOP_CHILD_TURNS_MAX_REVIEWER` is not touched
by it: what changed is what a round is handed, not how long it may look. `prompt#reviewerInputsAreBoundedAndTheCutIsNamed`
holds both halves — the round under the cap carries no line about one, and the round over it hands the head and names
what the cut left out, in the prompt, in the index and in the state the report prints from.

A findings file the run writes beside an item is not a round's input, and its quote is bounded by the same key:
`review_findings_part` cuts it at the line boundary the cap falls on and names in the `[LOOP-CUT: …]` marker how many
of the report's finding lines the quote carries, so a cap that lands on a newline never drops the whole line it ends
and a cap inside a line never hands the fragment it left (issue #1046).

**A round a bound ended is restarted in the same run, not handed forward** (issue #918). `LOOP_REVIEW_RESTART_MAX`
(`1` in `tools/loop/loop.conf`, `0` or absent = no restart) is how many times one round may be restarted after a bound
of the run's own ended it; the restart is a fresh session on the same bounded input, and it is handed what the cut
round had written — its `BLOCKING:`/`NOTE:` lines, the path they were written to, and the report of the round before
the gate when there was one. The item's record keeps it (`state.sh done --review-restart`, printed by the report as
`rounds a bound cut and the run restarted:`), because a round that answered after a restart must not read in the
record as a round that answered first time, and only a **second** bound is the `cut` the next run resumes. Three
things are not the restart's: the round number (`metrics.reviewRounds` stays where it was — one round, read twice), the
announcement on the branch (`record-review-round … requested` stands), and the run's own deadline, which is what
stops a restart from being started at all, since a child begun past the clock is ended on its first second and the
reason a reader then gets is the clock's rather than the bound's. It exists because a cut is right about the item and
was wrong about the round: on the run the item cites (#861) the round ended at `LOOP_CHILD_TURNS_MAX_REVIEWER=110`
turns with **no refusal in any of the 110** — an unfinished reading, not an objection — after 21.08 M of that run's
65.21 M cache-read (32.3 %) and 70 m 26 s of its 209 item minutes (33.7 %), on a diff its own worker had spent 329
turns and 461 calls making, and the item became a person's round. A fresh session is also the cheaper half of the two:
it re-reads the capped input rather than the conversation the ended reading had paged for 110 turns, which is the half
`LOOP_ITEM_CONTEXT_MAX`'s continuation already buys for the item's own worker. Deriving the bound from the diff
instead — the item's other arm — is recorded beside the key in `loop.conf` and not taken: it needs a measured reading
rate per turn, which this archive does not carry, and the input cap fixes what there is to read anyway.
`run#aBoundCutRoundIsRestartedWithItsFindings` holds the round after the gate and `run#aPreGateReviewEndedAtItsBoundNamesIt`
the one before it.

**Where a stop bound sits** (measured 2026-11-06, issue #786; re-read 2026-11-09 for #804 and #842, and 2026-11-25 for
#1085): each value is the archive's own p95 or above, per role — except the reviewer's, which is a median and is argued
in its own row — and the value a run applies is the one `tools/loop/loop.conf` records —
the two are stated together, one row per role, because a measurement and the bound it set move apart and a reader has
to be able to tell which figure they are reading. `tools/check-doc-values.sh` compares every row with the profile and
reddens the gate when one drifts, printing `LOOP-CHILD-TURNS-MAX: <role> prose <n> config <n>`.

| role (`LOOP_CHILD_TURNS_MAX_<ROLE>`) | records | the measurement that set it |
|---|---|---|
| `LOOP_CHILD_TURNS_MAX_WORKER` | 300 | p50 77.5, p75 104, p90 138.5, p95 161.8, p99 196.6, max 219 over 346 sessions — 200 sat above the p99, where the 170 it replaced (the p95) ended 3–5 % of workers (issue #804); moved to 300 on 2026-12-07, because a `tools/loop/**` item reached **272** turns and was cut at 200 (#1264): those 346 sessions were mostly product items, and the engine's own files are what an engine change must read |
| `LOOP_CHILD_TURNS_MAX_WORKER_GATE` | 100 | p50 37, p75 47.5, p90 67, p95 69, max 71 over 11 sessions — 80 was that maximum plus a margin and still ended #790's gate child at 80 turns, so 100 is 1.4× the observed maximum (issue #804) |
| `LOOP_CHILD_TURNS_MAX_WORKER_TAIL` | 120 | p50 27.5, p75 37.5, p90 43.4, p95 56.2, max 60 over 20 tails — but those are the tails that finished, and 9 of the 2026-12-31 evening's cuts ended at the old 65 with the tree finished and the item unclosed, because the tail is the phase that verifies, gates, archives and closes; it takes the reviewer's own 120 (measured 2026-12-31, `599ef7ac6`), not a p95 of the tails that stopped early |
| `LOOP_CHILD_TURNS_MAX_WORKER_REWORK` | 150 | 11 at the least, 60 at the median, 100 at the p95 over 109 rework sessions; 150 is a measured experiment and not a second p95 (issue #842) |
| `LOOP_CHILD_TURNS_MAX_REVIEWER` | 120 | **a median, not a p95** (issue #1085): p25 74, median 81, p75 99, max 110 over the 37 of the archive's 65 reviewer sessions that ended with a `VERDICT:` line (`tools/loop-spend.py`; the other 28 ended with no verdict, 20 of all 65 at exactly the old 110) — the bound here decides whether a round that would answer may finish, not which runaway to end, and 8 of the 12 sessions of the 2026-11-24 window ended at the 110 this key carried with no refusal in them. Moved to 120 on 2026-12-10 from the archive rather than from a guess: over the 383 finished items in `.pi/issue-loop/runs/` the cuts group by the bound that ended them, and this key heads that list at **50 of 134** — more than the worker's 31, the bound raised to 300 two days earlier — and a round that ends at 81 leaves the run with a cut it already paid for, the item handed back with no verdict while the next round re-reads the same tree |
| `LOOP_CHILD_TURNS_MAX_REVIEWER_PRE_GATE` | 110 | n=12, p50 40, p95 55, max 55, every session censored at the old bound of 55 — too small a sample for a number of its own, and not the review round's 81 either: it keeps the 110 the review round carried before issue #1085 |

The first values sat at the **p75 of a twelve-session sample**, and the first run
that used them ended three of its six items' workers at exactly 110 turns after 4.5–12 min, each leaving a 4–6 k-line
patch behind, and stopped on the streak with 324 of its 480 minutes unused; over the whole archive **77 of 346 worker
sessions (22 %) sit at or over 110**, which is what a stop bound at p75 buys. A bound above the population costs one
runaway child (~18 Mtok at the measured 106 k tokens a turn), and the token band is what flags that item; the cost a
bound at p75 pays is the item that was working.

**Two values are not a p95** (issues #842 and #1085). The reviewer's is a **median** of the rounds that reached a
verdict — 81 over 37 sessions, and its row carries the population — because that bound decides whether a round that
would answer may finish, and a p95 of a sample censored at the ceiling it set can only return that ceiling (the 110
whose 20 of 65 sessions sit exactly on it). The rework round's key is an experiment instead — the table's
`LOOP_CHILD_TURNS_MAX_WORKER_REWORK` row carries the figure and the measurement that set it — and 100 was that
role's p95 over 109 sessions — the rule above, applied, and not a mistake in it. What moves the value is the one
reading a distribution cannot give: which bound actually fired. The run started 2026-11-09T21:42:41Z cut seven items,
six of them at or just past `LOOP_ITEM_CONTEXT_MAX` (200 949, 201 500, 201 545, 202 253, 202 372, 202 961 — 0.5 % to
1.5 % over) and one, #831, at 199 178, **0.4 % under** it, ended by this key after 100 turns: there the turn count and
not the token stop ended the item. **A turn is priced at the context it re-reads**, not at the item's blended average:
that rework child averaged **105 511** tokens a turn over its last 100 turns (`turn_end` `input + cacheRead` on
`.pi/issue-loop/items/831/events.jsonl`) and read **199 178** on its last one, so fifty more turns is **≈ 5.3–10.0
Mtok, 4.8–9.1 %** of the run's 109 847 773 — not the 4.1 Mtok / 3.7 % the item's all-phase average gives
(16 252 700 / 198 = 82 084 a turn, a worker-and-gate rate charged to a rework turn).

**What the raise cannot be tested on is that item.** #831 sat **822 tokens** under the 200 000 context stop while its
context rose **2 592 tokens a turn** (last 20 turns: 147 345 → 199 178), so the context arm ends that child within
about one more turn and the bound in that row never applies to it. What the experiment reads is a rework child that is
**context-light** — one that reaches that row's bound with room left under the context stop — judged on the two figures the
raise was granted on: the **overshoot** of the items the bounds cut, and the share of the run's spend that falls
**after the earlier of the first gate and the first focused suite run** (78 % of 70.2 Mtok, 54.6 Mtok that run),
because a larger bound buys more of the tail a cut was made of and never a promise that the item would have landed.
The value is **provisional** until that reading exists: until a run's cut items and that tail have been read against
the 2026-11-09 six-over/one-under split,
the reading is a `tasks.md` item of the change that moved the key and not a fact of the configuration. The
counter-weight is #686: the 35 items past 250 turns held **878 of
1 982 Mtok (44 %)** of the archive's spend, which is why this is fifty turns on one role and not a raise of the
population. The **context** stop is not raised beside it — its refusal is recorded below, and #836's `NOT_PLANNED` is
why the lever that moves is a turn count inside the provider's window and not the token bound.

The bound was the item's first (one count over the stream every child appends to), and that made it decide *which
phase* was discarded rather than whether the item was converging: measured 2026-11-05 over the ten items that ran
all five phases (`.pi/issue-loop/items`, per-child `turn_end` counts), #780 spent 80/34/42/41 turns on its worker,
its round before the gate, its gate and its tail and the round-1 reviewer was ended at 53 of the same 250, and #767's
round-2 worker got three turns before the item's pot ended it; six of that day's eight blocks were this bound, while
the two items that closed used 192 and 241 of it. Each value is the same measurement per role, so a phase is
bounded by its own work; the p95 rule stated above replaced the first per-role numbers, which were that
population's p75 (worker p75 104 over the archive's 341 worker sessions, review round p75 40 over 232, the round
before the gate p75 46, the gate child p75 50, the tail p75 39 over the ten post-#758 items). The
**item's** total is no longer a stop: it is still counted (`metrics.turns`) and reported (the
`calls:` line), the way the token band is.

A turn is a unit of **shape**, not of cost (issue #760): every turn re-reads the whole conversation, so a count of
turns bounds how many times the conversation is paid for and never what one payment costs, and the turn bound
therefore fires at a price it cannot see. So a third bound is priced in what a turn costs, from the reading the
report already takes (`tools/loop/state.sh`'s `child_usage_json`: the greatest `input + cacheRead` a usage record
reports, or a compaction's `tokensBefore`) but which nothing read while a child ran: `LOOP_ITEM_CONTEXT_WARN` prints one `LOOP-CONTEXT:` line naming the reading, and takes the split the configuration
calls the cheaper half of the bound below it (issue #856): the item's first worker is ended there, below the stop, and
the run continues it from the work it left exactly as the continuation issue #851 landed for a child the stop ends —
one child, the kept patch applied onto the branch's `HEAD`, recorded `worker-checkpoint` where the stop's is
`worker-continuation`. The split is taken only when the worker left work in the tree (the run reads
`git status --porcelain` at the crossing): a worker that reaches the checkpoint with nothing to continue runs on to
its recorded stop. `LOOP_ITEM_CONTEXT_MAX` still ends every child exactly as the turn bound does, its transcript
carrying `LOOP-TIMEOUT: the child reached the recorded context bound of <n> tokens (LOOP_ITEM_CONTEXT_MAX) at <m>
tokens`. Measured over the 300 item records of
`.pi/issue-loop/run.json` and `runs/*.json` (2026-11-05): the largest context per item is p50 107 669, p75 143 124,
p90 174 984, p95 191 815, maximum 244 764. The checkpoint is **90 000**, not that p75 (issue #1003): the p75 was the
reading while the key only printed a line, and since #856 the split pays the session's baseline a second time while it
saves only the turns after the crossing, so the reading is the split's own — re-taken 2026-11-22 over the 53 items under
`.pi/issue-loop/items`, as-is 1 055 Mtok, at 143 124 989 Mtok with 28 items split, at 90 000 866 Mtok with 41 split,
within 1 Mtok of the lowest total tried, and the highest reading on that plateau (`tools/loop/loop.conf` carries the table). The stop is 200 000, above the p95, where a turn costs 1.86× the archive's
median largest context; 10 of the 300 recorded items (3.3 %) reached it, and `evidence/context-distribution.txt`
lists them. Both are `0` or absent =
no bound, and neither replaces another: the turn bound still ends a session that batches badly at a small context.
The split is the item's **first worker** only: a continuation, a rework round, a gate, a tail and a review round run on
to their own bound, so one item cannot be split twice and the checkpoint cannot become a loop that never ends an item.
The split it names for the **cut** case is the same continuation (a patch the run that cut the child applies itself,
and one child from it), which the section on the cut below states and whose step is `worker-continuation`.

The continuation is handed what its predecessor **concluded**, not only what it read (issue #1751): the two worker
prompts owe a three-part block — what it established (with the pointer that proves each part), what it rejected and
why, and what it left — kept at the item's own directory as `conclusions.md` while the child works, so a bound that
ends it between turns still leaves it. `continuation_prep` (`tools/loop/child.sh`) resolves that path into the
continuation's prompt, or records `LOOP-CONCLUSIONS: absent` when the block is not there. The ledger names the paths a
child read; the block is the reasoning no re-read recovers, so a successor that inherits neither pays the baseline
again to re-derive it.

**The lever above that stop is refused, and the measurement is recorded here so a reader meets it before
re-proposing it** (issue #833). The run of 2026-11-07T19:53Z recorded three of its items past the bound — 200 427,
200 733 and 201 981 tokens against the recorded 200 000 — of which only 719's own record names `bound` as its stop
reason; 753 and 819 carry the reading and the kept patch and no stop reason, which is what their records were written
with. Each of the three had already written its red-on-HEAD case and its change before the run ended it
(`.pi/issue-loop/items/753`, `819`, `719`, whose kept patches carry 553 973, 509 913 and 512 102 bytes), so a wider bound
buys more of the tail the cuts are made of rather than the item a cut interrupted. The value therefore stays
200 000. What the bound owed is the reading of a kept patch and the rate beside it (#754, #809), and both have
landed: neither moves the number. The refusal has since been met twice and is extended here rather than written a
second time (one place per fact): #836 re-proposed 200 000 → 250 000 and was closed `NOT_PLANNED`, and the run of
2026-11-09T21:42:41Z put six of its seven cuts there — 200 949, 201 500, 201 545, 202 253, 202 372, 202 961, 0.5 % to
1.5 % over — while the seventh, #831 at 199 178, was ended by the rework round's **turn** bound instead, which is why
the lever #842 moved is that turn count (the table's `LOOP_CHILD_TURNS_MAX_WORKER_REWORK` row) and not this value.

**The refusal is scoped, not withdrawn: a role has its own context stop.** Measured on 2026-11-10 over that day's
three runs (`runs/2026-11-09T21:42:41Z.json`, `runs/2026-11-10T08:19:24Z.json`, `run.json`): 19 items attempted, 9
recorded `cut`, and **8 of the 9 ended at a largest context of 199 178–211 475** against the recorded 200 000 — 0.4 %
under the stop to 5.7 % over — while the six items that closed read 114 522, 116 750, 155 145, 174 700, 191 637 and
192 886, the largest **3.6 % under** it. So the stop sat inside the population that finishes. Every one of the eight
belonged to the role whose work *is* reading the item: four to the rework worker that answers a finding list
(`reviewVerdict: round2-ended`) and three to the review round that reads the diff (`cut-short`). That is a
population the refusal above never measured — it measured the worker's diagnosis and the gate — so
`LOOP_ITEM_CONTEXT_MAX_WORKER_REWORK` and `LOOP_ITEM_CONTEXT_MAX_REVIEWER` record **250 000**, the archive's own
maximum largest context (244 764 over 300 item records) rounded up, and the four work phases inherit the item's
200 000 by recording no key. The lever is read through the child's role, as its turns already are, and the run's
header prints every figure beside them. The cost is the same one the rework turn count accepted: a reading session
that runs away is ended 50 000 tokens later, at 2.3× the archive's median turn.

That rate is a figure of the **run** and not of one item, so the report prints it (issue #809): the run of
2026-11-06 21:19Z ended 2 of its 11 items at the stop — 18 % of what it attempted, 36 Mtok spent with nothing
landed — and every line describing them read `cut`, while no line said how often it happens, so a run at five times
the archive's rate printed the same shapes as a healthy one. The line is `bound:` beside the token band:
`bound: 2 of 11 items (18.2 %) · archive: 11 of 247 items whose record names a mechanism (4.5 %) · #791 190 turns,
16 files · #798 111 turns`. The class it counts is the record's own **result**, `cut` — the fifth result, which
exists only for a phase a bound the run enforces ended — beside the `blocked` + `stopReason: bound` pair a record
written before that result came into use carries. Counting the mechanism field alone under-reads the figure in the
one direction it exists to stop (measured 2026-11-10): a tree that wrote a round the run ended recorded it with no
class at all, so two of that day's three runs recorded three cuts each while the line named none of them. The class
covers a round since the run's item #898 exposed the cut, and a record written before it still answers by its result — the wider field is the
one that cannot be narrowed. The items are named with what each kept, which is why
`state.sh done --leftover` records `leftoverFiles` beside the path: the patch states how many files it carries and a
count passed in beside it is a second account that can disagree, so the count is read from the file, and a path that
does not resolve records nothing rather than `0 files`. It is a **measurement, never a stop** — no key bounds a rate
and no item's outcome reads it — and what a rate over the bound should then change is the item's question, not this
line's (`run#childPastItsContextBoundIsCut` pins the stop, `report#theBoundRateIsNamed` the line).

**The run's report says what share of its work reached its rule** (issue #1113, the third arm of #974). The gate
resolves a report's `LOOP-ROUTE: <doc> §<id>` line (C6 in `evidence-check.sh`, added by #1080) and the report block
carries one from the next run on (#1081) — and neither printed a figure: C6's counts went into the round's own log,
which no record reads back, so a run that routed every item and a run that routed none printed the same report, and
#974's "Measure after" had no number to move from its 55 % baseline. The line is `route:`, printed beside `bound:`
because both answer how often the run misses a rule it enforces:
`route: 2 of 3 item(s) whose report routes (66.7 %) · archive: 28 of 28 (100.0 %)`. Its population is the items whose
record names a change carrying at least one route line — the items that wrote a report, which is the population #974
counts — so an item naming no change, and a change carrying no route line, are outside the denominator rather than
read as a miss: an item that could never be counted a hit inflates the denominator, and the figure would fall as the
tree heals, which is the one direction it exists to expose. The change is the field the record already keeps
(`state.sh done --change`), resolved live first and in the archive second, because a landed item's change is an
archive entry by the time its run is read; the resolution itself is `lib.sh`'s (`loop_route_lines`, `loop_route_ids`,
`loop_route_resolves`), the one C6 applies, so the two readers cannot disagree and one mutation reddens both
(`1113.1` in `loop-mutations.sh`, beside `974.1`). Measured on this tree (2026-11-28): of the 238 archived run states'
219 item records, 135 name a change, 97 of those directories are still held, **28 carry a route line and 28 of the 28
resolve** — the archived figure the line prints; 28.9 % of the items whose change the tree still holds carry a route
line at all, which is the number beside #974's 55 % that has to rise. What a rate over the route should then change is
the item's question, not this line's; `report#theRouteShareIsPrinted` pins the line,
`report#anItemWithNoRouteIsOutsideTheCount` the denominator and `report#theRouteShareNamesItsDenominator` the archived
lookup.

**The work a cut keeps is gated before the item ends** (issue #885). The run of 2026-11-13T05:47:11Z cut #862 at
200 297 tokens and #875 at 205 503 — 38.0 Mtok with no verdict — kept both patches, recorded no gate result for either,
and owed the caller two resume actions and nothing measured about the work that exists; the recorded precedent for a
patch applied one run later is that it fails on a base that has moved (2 of 2). So the cut arm runs the profile's gate
(`LOOP_GATE_CMD`) on the tree the ended child left, **before** the item ends, and records the result in the item's
record as `cutGate: {result, log}` (`state.sh done --cut-gate <log> --cut-gate-result passed|failed|bound`) with the
log at `<item dir>/cut-gate.log`; the note the caller's `resume #N` line carries says which result it was. The item
still ends `cut` and its `stopReason` still names the bound: a gate result is not a verdict, so the ceiling that keeps
an item finite is untouched and incomplete work is never manufactured into `blocked`. Three guards keep that ceiling
honest — the gate is not started past the run's own `deadlineEpoch` (a phase started past the clock is ended on its
first second, which is why the continuation is refused there too), not started over a patch that carries no file
(`keep_leftovers`' preamble is not a tree to measure), and not started where the change root carries no gate at all (a
`failed` recorded for a command that never existed is a finding nobody made). Its clock is `LOOP_GATE_STEP_MAX_SECONDS`
or what the run has left, whichever runs out first. `run#aCutRunsItsGateOnTheKeptWork` pins the gate and the record,
`run#aCutWhosePatchDoesNotApplyIsLeftCut` the empty case, and `885.1` in `loop-mutations.sh` the arm itself.

**The gate a cut starts is the run's own job, and the run's end ends it** (issue #1266). That gate runs under `set -m`
in a process group of its own, held beside the run's `$active_child`, so `on_exit` can end it: a run that takes a signal
while its cut gate runs ends that gate before it writes the item. Left as a foreground command it was one the shell's
trap cannot run beside — a trapped signal waits for the foreground command to return — so the harness's grace expired
and its untrappable kill left the gate writing `<item dir>/cut-gate.log` at a tree the next run had already replaced,
with the item's record naming no gate result at all. A run ended inside that gate records `cutGate.result: bound` beside
the log the gate was writing: the result the run's own end stands to it, in place of the null an item with no gate
carries. `run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound` pins both hands, and `1266.1` in `loop-mutations.sh`
the one call that ends the group.

The run's own deadline bounds that child as well: the wait reads `run.deadlineEpoch` from the run's state once a
second — the deadline is a whole-second clock, and reading it on every look would spend the finer granularity's
saving on two forks — and a child still running when the deadline passes is ended exactly as the cap ends one — its
transcript carries `LOOP-DEADLINE: the run's deadline passed at <deadlineAt> …` beside the `LOOP-TIMEOUT` line,
and the run records the deadline as its stop, so a run that ends there is not replaced as one that "never
recorded a stop reason". Every child is read back that way, the reviewer of a review round included: a round whose
transcript carries `LOOP-DEADLINE` was cut rather than answered, so no retry and no rework worker follows it and
the item is not escalated (the round-1 review of #674).

A reason a bound-ended round leaves on the item quotes the child's own `LOOP-TIMEOUT` line, so it names the bound
and the figure it reached instead of offering `one of its spend bounds` in their place — #753's and #819's records
carried 200 427 and 200 733 tokens against the 200 000 stop, and a reason that named neither the context bound nor
its reading (issue #829).

Measured 2026-10-20: eleven of fifteen stuck runs were
past their own `--minutes 90`,
the longest heartbeat read `291m30s`, and not one carried a `LOOP-TIMEOUT` line although the cap was 2 700 s
(#227). The completion record the wait ends on is cleared **before** the child is started, not after it: cleared
after, a child that finished inside the window between the fork and the clear had its own record deleted, and
the run waited the cap's length for a child that had already exited — the same symptom, one fork wide.

The clock and the gate are not what a run spent. What an item cost in tokens had no bound either: the report
printed an item's tokens, its largest context and a run-level total and compared them with nothing, so a run that
cost twice what the one before it cost printed the same shapes as a healthy one — over the archive's states the
per-item median rose from 9.51 M to 18.30 M tokens across three days and no report said a word, and the drift was
found only by reading every child's event stream by hand (issue #662). `LOOP_ITEM_TOKENS_WARN` records the band
— 16 858 818, the p75 of the 164 items whose spend a state records, 1.95× their median of 8 656 911 (p90 22 958
848, maximum 44 163 688; read over `.pi/issue-loop/run.json` and `runs/*.json`) — and it is the p75 rather than the
p90 because "twice what it used to" is where 1.95× sits, while 2.65× would sit above most
of the items of the run that was missed, whose per-item median had already reached 18.30 M. The cost is a flag on
about one item in four, the hardest among them — which is the point, since a regression multiplies exactly those.
Nothing in the run reads the key: an item above the band is worked, reviewed, gated and closed exactly as before,
and a project that records no key (or `0`) flags nothing. *Why* an item cost what it did stays the analysis
question, and `tools/loop-spend.py` (skill `loop-spend`) is its tool.

The band bounds *what* an item cost; the shape it spent it in had no number either (issue #757). Every cost in
this loop is turns times context — a turn re-reads the whole conversation — so a session that makes one tool call
per turn pays the conversation again for every independent read it could have batched, and nothing in the report
said so. Measured over `.pi/issue-loop/items` (227 items, 2026-11-03, the streams `tools/loop-spend.py` reads):
**36 825 `tool_execution_end` lines in 33 183 `turn_end` lines — 1.11 calls per turn** — at 78 k tokens a turn and
97 % of the spend charged as cache read; per item p10 0.99, p25 1.05, p50 1.11, p75 1.22, p90 1.32, maximum 1.61,
so no item of the archive ever amortised two calls in a turn. The state now records the two counts the rate is
derived from (`metrics.calls`, `metrics.turns`, summed over the item's children exactly as its tokens are), the
table prints the item's own ratio in a column appended after the band, and the report's trend prints the run's
ratio beside the items below the floor `LOOP_ITEM_CALLS_PER_TURN_MIN` records — 1.05, the archive's p25, which
names the worst quarter, the band the single-call chain sits in. It is the token band's mirror in every other
respect: a **warning, never a stop**, nothing in the run reads the key, and `0` or no key prints the floor as off
rather than as `none`. The rule the number implies is in the worker's prompt: independent reads, greps and lookups
belong in **one** turn, and a path already read is cited rather than opened again. The levers that raise the ratio
are that rule, `tools/look.sh` (#687) and the session split at the first gate (#688); the **stops** it complements are
the per-role turn bounds (`LOOP_CHILD_TURNS_MAX_<ROLE>`) and the item's context bound (`LOOP_ITEM_CONTEXT_MAX`, issue
#760), which end a child inside one unbounded grind.

The shape was one number; **where the spend went** was none (issue #759). Measured over the same archive (227
items, 2026-11-03, the streams' own `tool_execution_end` durations): **89.6 h spent, of which model time 30.1 h,
the loop's gate 35.1 h and the loop's own self-tests 11.6 h — and 1 581 of 2 591 Mtok, 61 %, spent after the
earlier of the item's first gate and its first focused suite run**, the reviewer holding 402 Mtok against the
worker's 2 168. Not one of those splits was in a report the loop had written; they were readable only by summing the
raw streams by hand. A run that paid two thirds of its clock inside the gate and a run that paid it reading printed
the same shapes — the defect
`LOOP_ITEM_TOKENS_WARN` was added to cure one level down (#662). The item's record now carries the three splits,
read from the stream `state.sh done` already opens: `metrics.phases` (the turns' own `durationMs` as model time, the
`tool_execution_end` durations of the calls whose command runs the project's declared gate (`LOOP_GATE_CMD`) or one of
the checks the profile's own map names (`LOOP_GATE_SUITES`, `LOOP_GATE_FIRST_STEPS`, `LOOP_GATE_COMPILED_CMD`) as the
gate, every other tool's as the third bucket — three disjoint buckets, since a turn's duration is the model response
and a tool's the execution after it), `metrics.gateRepeat` beside it (the part of that gate no `gate.sh` call paid —
the checks a child ran by hand, narrowed to a case since issue #937, counted and timed, `null` where a child ran none,
issue #857: 674 s in the four
largest check calls of item #849's stream, whose order puts the two largest *before* its gate),
`metrics.roles` (each session's tokens keyed by the role its prompt **path**
names — `worker-tail` is the tail, which a role read from the word "reviewer" alone would fold into the worker, and
`reviewer-pre-gate` is the round the gate follows, which that same word folded into the reviewer's figure until issue
#864 gave it a bucket of its own: item #859 of the run of 2026-11-11T20:36:10Z recorded `reviewer: 5576103` of that
run's 9 840 445 tokens, 56.7 %, with two reviewers inside the one number), with
`metrics.roleModels` beside it (those turns' tokens keyed by the model each `turn_end` message named — `responseModel`
when the provider reported one, else `model` — so a role that answered on two models is two tallies rather than one row
priced at whichever came first, and the report reads `role (model) tokens` while a role no model explained keeps a row
of the role alone, and a state that records no model keeps the role totals and names none), and
`metrics.afterGate` (the tokens from a session's first gate turn on, and that session's own tokens). The report's
trend prints the run's three sums beside each other, each `-` with its reason where nothing was measured, and names
the part of the gate bucket no gate run paid (the profile's map is what makes a suite a child ran by hand the gate's
work rather than ordinary tool time, `gate.sh --plan` its own list of commands and so no run of anything). It is a
figure, never a stop: nothing in the run reads it, and the keys it would bound do not exist yet.

**A split is only a split if the parts are the whole** (issue #832). Measured on the run of 2026-11-07T19:53:44Z
(`.pi/issue-loop/runs/2026-11-07T19:53:44Z.json`; the totals read with `jq` and kept in
`evidence/measure-run-totals.log` under
`openspec/changes/archive/2026-11-11-fix-the-spend-splits-reconcile-with-their-totals/`): its thirteen items recorded
**73 220 472 tokens against 55 676 163 under a role — 17 544 309, 24 %, that the trend printed inside no bucket and
never named** — while the phase line's three buckets held 7 586 s of the same run's 24 104 s window. Two measures were
printed as one. The role split is folded from the `session` records, and a `turn_end` that stands before the first one
was counted in `metrics.tokens` and in no bucket: a `stream_rotation` takes the head of a stream (item 738's own
stream keeps its one `session` record at line 14 254 of 21 310, with **34** `turn_end` records standing before it whose
usage sums to 2 311 165 — `evidence/real-stream-738.log`, and `evidence/measure-stream-timestamps.log` for the line
counts — while the 138 turns that same rotation dropped are absent from the stream altogether, so no reader counts
them and no bucket holds them), and a harness can write the record late. Those turns are now
the bucket `metrics.roles.unattributed`, beside the roles' own, and the trend prints every bucket the record holds
rather than the fixed list it was written with — so the buckets add up to the tokens the line is over, including a turn the stream
ends **inside**: a child the run ended at a bound leaves a last `message_update` whose `turn_end` never arrives, and
that usage is a turn of the region it stands in, not a remainder (measured: 200 800 tokens of item 819's 6 489 672). The clock cannot be split
that way: the stream carries a `timestamp` on 3 of item 808's 22 125 events, all of them `session` records (the same
log), so no reader can bound what a child spent outside a turn and outside a tool call. The phases line prints that
remainder instead of inventing a bucket for it — `… · 12.8 s over 1 item, 30 % of the 42 s of item wall — 29.2 s of it
in neither a turn nor a tool` — the share taken of the wall the items that recorded a phase figure *and* a wall
recorded, so the two halves are over one set only where every item of it recorded a wall; an item that recorded
phases and no wall is in the numerator and not in the denominator.

**The gate share and the outside-items window are read from the record, not from a log** (issue #883). Two lines the
trend was silent about, and both are sums of fields the state already held, so neither needed a field or a place in
the engine contract: `gate share:` divides the gate bucket of each item that recorded one by its own `metrics.wallSeconds`
— in tenths, because 60.4 % and 58.8 % are told apart only by the tenth, and it names the worst two items — and
`outside items:` subtracts the summed item walls and the run's recorded waits (`.run.holds[].seconds`) from the window
`state.sh` reads out of `.run.startedEpoch` and `.run.stop.at`. Measured on the run of 2026-11-13T05:47:11Z: item #853
spent 4 568 s of its 5 709 s (80 %) in a gate, #865 60.4 % and #864 58.8 %; the window held 45 173 s against 22 925 s of
item wall, so **22 247 s — 49.3 % — stood outside every item the run took**. The window is the difference of two recorded
instants, never a second reading of the clock, which is why `report.sh` prints `-` with its reason where the state holds
no window, no phase durations, or no item time in a gate — a dash names which of the three is missing instead of printing
a figure no record holds. What only a report can know stays a **derivation and says so** in its line: the phase line's "in
neither a turn nor a tool" remainder and the outside-items figure are subtractions over recorded numbers, while every
figure that enters them was written by the arm that measured it.

**The gate a share is taken at is the call that ran it** (issue #830). Measured 2026-11-10 over the five items that
were filed as two thirds of a run spent after the earlier of its first gate and its first focused suite run: the
streams are the run's own record (`.pi/issue-loop/items/{719,738,808,810,819}/events.jsonl`, gitignored), read with the
probe and its log this project versions — `evidence/split-point.jq` and `evidence/split-point.log` under
`openspec/changes/archive/2026-11-10-fix-a-gate-mention-is-not-a-gate-run/` — so the pointer a reader of the tree
follows is the archived log, and the item directory is named as where it was read. Every session those records split
was split at `gate.sh --plan` — the call the worker's Phase D asks for **first** — or at a `sed`/`grep`/`git show`
over the gate's own file, so the share printed as spend after the gate was the item's own derivation (50 %, 79 % and
89 % of three of the sessions; 41 % and 55 % of the other two). The tail is not that session: since #744 the gate ends
the child that ran it and `tail_after_gate` (`tools/loop/run.sh:1865`) starts a fresh one. The engine reads the
command's **program** — behind the `VAR=value` assignments, the `cd …` prefix and the seven wrappers a child writes,
`bash`, `sh`, `exec`, `command`, `timeout <n>`, `env` and `nohup` — and a `--plan` call asks what a delta owes and runs
no step; a command whose argument is the gate's path is neither.

**The wait's granularity is a fraction of a second**, and that is separate from how often it reports. The poll that
watches for the child's own completion record sleeps `LOOP_POLL_SECONDS` (default 0.05) and the heartbeat beside it
reports on elapsed **seconds** (`SECONDS` against its own base), not on the number of looks it took, so
`LOOP_PROGRESS_SECONDS` still means seconds of wall clock. Measured 2026-10-22 (issue #259): with a whole second in
both places a child that answered at once still cost the run 1–2 s of pure sleep, one run case drives up to three
children, and a copy of the engine whose `sleep 1` became `sleep 0.05` ran `run#recordsAFailedReviewOnTheBranch` in
9 s instead of 15 s — 40 % of that case was the sleep. Re-measured with the case that now guards it, on the base
this was fixed from: 2 008 ms to notice a worker that answered in 150 ms, and 261 ms after. The cap and the deadline
are unchanged whole-second clocks, and the `TERM`→`KILL` grace after either fires is still one second.

**A case is held to a bound, and a stopped run keeps what it found.** The self-test bounds every case it starts with
`LOOP_CASE_MAX_SECONDS` (default 900) and answers one that outran it with `FAIL <case> (exceeded <n> s)` after ending
its process group, and a case's lines reach the suite's own log — prefixed with the case's name — **while it runs**, so
a case that has not ended still names itself. Measured 2026-10-25 (issue #308): a case that never returned held the
suite, and the gate behind it, for **56 minutes**; the gate's log showed 222 `PASS` lines and then fifty minutes of
nothing; the worker that ran that gate was ended by its own `LOOP_CHILD_MAX_SECONDS` with the item's work
uncommitted; and the next item's start was refused for the dirty tree, whose only named repair was
`--reset-worktree` — the work of that item had to be reconstructed by hand from `git status` and a diff (a previous
session had done the same by hand for #260). A run ended by a signal now ends the heartbeat it started: the heartbeat
beside a child is a job of the run's own shell and not a member of the child's group, and the `$stop` file it loops on
is only created where the wait returns — an orphan was still printing `running 56m00s` after its run had exited, and
another, from a self-test of the day before, stood until the next afternoon. Both paths that stop on a dirty tree — the
child the cap or the deadline ended, and the start the worktree refused — write the work they found to
`<item dir>/leftover-from-killed-run.patch` before the run moves on: the tracked diff against `HEAD` (staged and
unstaged, because a refused `end-item` leaves its work staged), each untracked file, and the ignored files under
`LOOP_UNTRACKED_RECORD_DIR` — every other ignored path is named in the patch's header instead of copied, and so is any
file above the size bound. The change directory the run copied into the item's worktree is not the item's work: the
patch names that path in its header, states how many paths it left out, and never copies any path under it (issue
#1531). The tree is still kept exactly as the child left it: the patch is a record **beside** it,
never a replacement, and nothing is committed. The suite's slowest case is 9–15 s, and all 223 cases took 273 s on the
same day.

That bound is the suite's backstop and not the clock a case keeps for itself. A case that starts a process and waits
for it (`tools/loop/tests/loop-cases.sh`'s `wait_for_pid_end`, `CASE_WAIT_TICKS` = 30 s) answers that wait at its own
ticks and names the process and what it read when the process outlives them, because the suite's bound is minutes
times the pool's width: measured 2026-11-11 in a 16-case pool, `run#aHupEndedRunRecordsItsStopAndUnpicksItsItem` sent
its `SIGHUP` into a run that had already ended (`expected '129', got '0'`) and, in a four-way pool of the whole
413-case set, held its run, its stub child and the adapter above it for the ten minutes the suite was left running
before it was ended by hand.

**The clock a case keeps is the pool's width, not a duration the host measured** (issues #928, #949). The 30 s was a
fact about the *run* — thirty times the 1 s `TERM`→`KILL` grace a run's trap gives its child — spent as one about the
machine, and a host carrying four sibling suites stretches those same one-second operations past it:
`/tmp/full925.log` records the HUP case red (`a run that took HUP did not end inside 300 ticks (status 124)`) while a
focused run of the same tree passed, and the state it printed named a stop the run *had* recorded, i.e. the wait ran
out while the run was ending. So the wait is answered by what the case asserts and not by a count: `wait_for_run_stop`
polls `.run.stop.reason` and the item's result in the state the run writes every third tick, gives the run's remaining
end — the label's removal, its item's record, the unlock, the exit — a 5 s grace once both facts are there, and on the
deadline reads the state once more, so a trap that never ran and a trap that recorded everything and did not end are
told apart by what the state says instead of by how many ticks elapsed.

#928 gave that wait a deadline of ten times the staging the case itself measured, floored at 30 s and capped at 120 s.
That derivation is a factor of a duration the load has already stretched, and it ran out on 2026-11-17: the
`--from-git 5330313b` leg of a base-red whose gate pool carried four steps (`./gradlew test`,
`loop-mutations --check`, `mutations-selftest`) recorded the HUP case's staging at **10 286 ms**, so the wait allowed
**1 020 ticks**, and at that deadline the run's stop and its item were still empty
(`.pi/issue-loop/base-red.log:1029`) while the same case passed alone on the same tree. Nothing in that figure said by
how much the host would stretch the *end* — and the end is what the wait is for. What the load cannot stretch is how
many cases the suite starts beside the one that waits, so `stop_wait_deadline` derives the ceiling from the pool's
**width**: 30 s for every case the pool starts beside this one, read off `LOOP_SELFTEST_WORKERS` (exported by
`tools/loop/tests/loop-selftest.sh`), a pool of one when nothing names it, 120 s in a four-case pool and 480 s in the
sixteen-case pool this host runs. The cap is gone with the multiplication — a cap is another figure the host cannot
answer for — and it is not needed: at 30 s against `LOOP_CASE_MAX_SECONDS` times the pool, the wait spends a thirtieth
of the slot the suite gives the case, so it can never be red for a reason the case's own bound would not also report.
`run#theStopWaitIsDecidedByTheStateTheRunWrites` holds the ceiling (a pool of one, of four, of sixteen, none of them a
function of a measured duration, and each inside the case's own bound) and the three readings still, and its red on
HEAD is `a pool of four allows 30 s per slot … expected '1200', got '300'`. The same defect had a second site in the
sibling case: its cleanup ended the run through `loop_end_pid`, whose 2 s `TERM`→`KILL` grace a sixteen-case pool
outlasts, so 14 of 16 concurrent runs of that case read an empty item; it sends the signal itself and waits for the
state under the same clock now, and 16 of 16 pass. `928.1` in `tools/loop/tests/loop-mutations.sh` removes the pool's
width so every host waits the quiet figure again, which is what reds the guard case in a four-case pool; `928.2`
removes the trap a signalled run answers HUP with so the run genuinely never stops — the HUP case still reds there, at
its ceiling and with an empty state named, which is the teeth a state-driven wait has to keep.

**The signal's disposition is the third thing that case stages** (issue #978), and the one its clock cannot buy.
`SIGHUP` arrives *ignored* in the gate's own tree: its steps are started detached with `nohup`, which sets `SIG_IGN`,
and the disposition is inherited through every `fork` and `exec` below it. POSIX gives a shell no way to trap or reset
a signal it was started with ignored — `trap 'on_signal 129 HUP' HUP` succeeds, prints nothing and installs nothing —
so a run started under `nohup` answers no `HUP` at all. Measured 2026-11-20
(`openspec/changes/archive/2026-11-20-fix-the-hup-case-stages-a-trappable-signal/evidence/dispositions.log` and
`…/evidence/dispositions-reset.log`): a shell started by `nohup` reads `SigIgn: 0000000000000005`, and a `kill -HUP`
of its own pid changes nothing — no trap runs and the shell lives on to print its `DONE` line; the same shell started
as `env --default-signal=HUP` reads `SigIgn: 0000000000000004` and its trap runs (`SigIgn`'s lowest bit is `SIGHUP`).
So the whole `--from-git` leg spent its 4800 ticks on a run no signal could end while a focused run of the same tree
passed, and no figure of the wait was at fault. The reset has to happen where the process is started, which is the
case: `run_loop_resetting_hup` starts `run.sh` through `env --default-signal=HUP` — a GNU coreutils flag (`env`
`--default-signal`; this host runs coreutils 9.12), so a host whose `env` has no such flag cannot start the run that
way at all — and the case asserts `SIGHUP`'s bit in the run's own `/proc/<pid>/status` before it signals (a host
without `/proc` skips that assertion rather than guessing), so a tree that loses the staging reds at that assertion,
naming the disposition, instead of at the deadline. `tools/loop/run.sh` is not the place for it — a disposition that
shell inherited ignored is one it cannot change. The same fact is stated for the case's own start in
`guidelines/BuildGate.md` §2b: a case that sends `SIGHUP` is started with a plain `&`, never `nohup`; that rule
covers the suite's start, this one covers the run the suite starts under the gate's own `nohup`.

Inside that bound the project's gate is what fills the log, and it streams: each suite's output is read from the
file the suite writes as the suite writes it, and the summary, the tally and the failure text are read from that
same file, so a suite that runs for a quarter of an hour shows its own lines instead of a two-line log. Measured
2026-10-23: a gate run held
its log at two lines while `tools/loop/tests/loop-selftest.sh` ran past eleven minutes, and an earlier red — a build that
died at configuration in 21 s — was found only in the Gradle daemon log, because the gate had kept its output in
a variable (#269).

**The steps that share nothing run together.** The four shell suites a `tools/loop/**` delta owes share nothing but
the read-only engine — each resolves a scratch tree of its own (`mktemp -d` per invocation) and writes a tally of its
own — and only the build has to be alone, because it owns the build directory the suites read through the
environment. The gate ran all five steps in one serial loop until issue #801: `run_step` held one output file, one
status record and one clock for the whole gate, so four independent suites were added instead of overlapped. The
engine now carries each owed step with the kind of list that owed it — `LOOP_GATE_FIRST_STEPS` and
`LOOP_GATE_COMPILED_CMD` run alone, and the suites that follow run up to `LOOP_GATE_POOL_JOBS` at a time (default 4;
`1` is the serial gate) — and each step keeps its own output, status, clock, tally, bound and console block, recorded
in the profile's order once the wave has drained. Measured on this host by the change's own probe (`evidence/pool-probe.sh`
in the change for issue #801): the same three 3 s stub suites cost **10 s** of gate wall clock with the pool at 1 —
the serial engine, and the clock the red case read on the base — and **3 s** with the pool at 3, each step still
writing its own tally. The shape a reader depends on is kept: a wave of one still streams its output while it runs
(#269), a wave
of several prints each step whole under its own `gate: <command>` … `— <n>s` block, which is what
`tools/gate-attribute.sh` attributes a failure and its step from, and a failing step still fails the gate with its own
numbers.

The lever a reader reaches here — raising the pool above 4 — is refused (issue #946). The profile of 2026-11-16
(`tools/loop/gate.sh --base-red --base c3545cfc07b6`) timed 59 steps in 1 772 s of step time, and the cost is not
distributed the way the lever assumes: five steps of 60 s or more hold 1 540 s (87 %) —
`tools/loop/tests/loop-selftest.sh --from-git` 828 s, `./gradlew test -PforceTests -PjvmTestsOnly
--no-build-cache` 423 s, and 109 s, 99 s and 81 s — and each is a single process, so a wider pool cannot shorten
one; the 46 steps under 10 s hold 54 s (3 %), and that is the entire surface the pool can overlap. Raising
`LOOP_GATE_POOL_JOBS` from 4 to 8 or 16 therefore moves the pre-flight's wall clock by seconds at best, while it
multiplies the host's load and the flakiness of the wall-clock cases
(`run#aHupTheRunNeverTookIsAnsweredAtTheCasesOwnClock`); the value stays 4. What does move the number is the
`--from-git` leg's own cost, the lazy per-step base-red (#944, landed) and the compiled step's configuration
(#945, open). If the lever is ever revisited, the case it owes is
`gate#thePoolSizeIsPaidForByTheStepsItOverlaps`: the pool's gain over serial is bounded by the sum of the steps
that can overlap, and this profile offers 54 s of them.

**A gate step is held to a bound of its own.** The run bounds the child and the self-test bounds a case, and a
*step* of the gate had no clock at all: measured 2026-10-25 (issue #311), one `tools/loop/tests/loop-selftest.sh` step held a
worker for its whole `LOOP_CHILD_MAX_SECONDS` — the item's gate log already read `LOOP-GATE: tests=558 failures=0
errors=0` and its evidence check already read `PASS` — the run ended that child, and the item was recorded `blocked`
with its work uncommitted. `gate.sh` now bounds every step with `LOOP_GATE_STEP_MAX_SECONDS` (default 1 800 s), read
from the profile like the other two clocks, and a step that reaches it is ended together with the processes it
started (`set -m`, then `loop_end_group`), named on the console (`— the step overran its bound of <n>s and was
ended`) and in a `LOOP-GATE-STEP:` line of its own tally, and counted as an **error** of that step — so the gate
exits non-zero and says which suite overran instead of silently spending the child's budget. The default is ~5× the
slowest step this host measured: 345 s for the whole build-and-test gate (`guidelines/Build.md` §2c, 2026-10-21,
16-core host), against 273 s for all 223 cases of the self-test the same week, and it leaves 900 s of a 2 700 s child
for the phases the gate is not.

**A step that is stopped rather than slow is named while it is stopped.** The wave poll ends a slot on three
conditions — the step's own status file, a bound already spent, and the clock reaching the bound — and a step that is
alive but not running satisfies none of them, so it printed nothing until its bound and was then reported as an
**overrun**, which is a different fact: an overrun is the step's own fault in the tally (`rc=124`, a
`LOOP-BASERED-STEP:…|1` line), so a base measurement can carry a red no case backs. Measured 2026-11-16 (issue #948):
the step `tools/tests/check-dex-gate-graph-selftest.sh` entered state `T` at 13:03:30Z, the base-red log stayed at
193 458 B until 13:33:31Z, and the bound then fired — thirty silent minutes in which the run looked like one watching
a slow step. One arm more now scans the step's **process group** for a member in state `T` (the leader alone is not
enough: a step is a subshell whose command is its child, and that freeze was found with its whole subtree) and prints
`gate: <command> — the step is stopped, not running (state T); the bound at <n> s is the only thing that will end it`
once per step, leaving the bound to end it — the line names the fact, it is not a second authority over a step's
clock. `gate#aStoppedStepIsNamedBeforeItsBound` is the case it owes, and it asserts both halves: one line, and the
overrun still recorded.

**What the spend was earned on.** `tools/loop-spend.py` reads each item's spend beside the outcome the run recorded
for it — `result`, `verdict` and `attempts`, joined from `runs/*.json` and `run.json` by `read_outcomes`
(`tools/loop-spend.py:247`) — and prints one `LOOP-SPEND-OUTCOME` line and one `Per outcome` row per result, where the
fresh share is `(input + output) / (input + output + cacheRead)`: the tokens the cache did not serve, against all that
the item billed. Over this archive's 304 items it buys no lever a price — the fresh share averages 4.9 % and
correlates with an item ending `done` at r = −0.002 — because item difficulty dominates the variance, the archive's
settings changed under the covariate and no arm was randomised
(`docs/2026-12-20-fresh-share-quality-analysis.md`, which is what an arm experiment would have to beat).

**What the in-flight ceiling counts.** `LOOP_MAX_IN_FLIGHT` counts the open pull requests that are not recorded as
conflicting: a request the forge reports as `CONFLICTING` is excluded, because no route this run has can land it,
while a request the forge has not computed yet (`UNKNOWN`) still counts, because an unknown state is not a conflict.
The count is the project's own `LOOP_OPEN_PRS_CMD`, so the engine keeps reading one integer and no portable file
learns the forge's vocabulary (issue #1494).

## §7c The gate and its suite


A *measured baseline* cannot stand in for that bound: the same gate measured 8m25s, 9m46s and 5m45s on three
occasions, and the same 5 680 tests took 3m47s on a quiet host and spent 30 min at 194 MB free RAM (the measurement
behind `LOOP_MIN_FREE_MIB` in the profile) — a budget raised from the last run's number is a guess about the next
one, and a hung step has no baseline at all. The bound answers the step that never returns, which is the state the
item was filed about.

A suite's numbers are only ever the suite's own: a suite that fails without writing a summary and without naming a
failing case of its own contributes an **error**, never a case. Its tally carries `tests="0"` with `errors="1"`,
and the gate's own line carries the error count beside the case and failure counts, so a reader can tell "no case
ran and it failed" from "one case failed". Measured 2026-10-23 (issue #268): a hand-run gate's compiled step died
at configuration (`Could not create task ':app:mergeNativeSbom'`, `BUILD FAILED in 21s`, no test task reached its
action) and its tally read `tests="1" failures="1"` — a number the suite never reported, in the record the run's
own check reads for a green claim.

A **case the suite named itself is a failure**, and the shape that names one is not the summary this tree's own
suites print: a JVM test task writes its `<task> FAILED`, one `<class> > <case> FAILED` per failing case and the
error under it, and no `M of N cases failed` line at all. Measured 2026-11-14 (issue #916): that shape — one task,
two `FAILED` lines, no summary — was tallied `tests=0 failures=0 errors=1`, so two broken tests read as one
environment error and the run could not tell "my change broke a test" from "the JVM fell over". `finish_step`
reads those per-test lines as the step's failures (the task's own line begins with `>`, which is what keeps its
header from being read as a case), and it is the only reading taken; a step the bound ended, and a step that named
no case, keep the error above. The case is
`gate#aTestFailureIsAFailureNotAnError`, and `tools/loop/tests/loop-mutations.sh` 916.1 the record that keeps it. The
other half — a step that named no per-test line while printing the throwable — is
`gate#aLoneAssertionErrorIsNotACase`, kept by record 916.2: an `AssertionError` text in the stream is not a case, and
counting it as one is the reading the elimination retired.

A tally's name is the command that wrote it, and it is never a dotfile: the profile's compiled command runs as
`./gradlew`, and the `./` is dropped before the name is built, so `ls` and a `*.xml` glob find the one tally that
records the build as well as `find` and `grep -r` do. Measured 2026-10-23 (issue #278): the name had kept the
leading `.`, and the round-3 reviewer of #273 counted five files where the directory held six, refusing a round on
a tally that was present.

**The directory a run writes its tallies into is that run's.** The directory is one path the profile names
(`LOOP_GATE_TALLY_DIR`) — one per tree, not one per run — and that is what made a step file of one run readable as
the next run's: measured 2026-11-10 (item #830), the directory of a green gate held a carrier stating one case, one
failure and the 1800 s overrun of a run that had been red for the self-test suite's own lock, and another stating
four failures of a suite that gate did not run — steps the gate never ran. Excluding them by mtime window took three
attempts, and the record was finally made from the gate's console instead
(`openspec/changes/archive/2026-11-10-fix-a-gate-mention-is-not-a-gate-run/evidence/gate-run-line.md` carries both
the numbers and that sentence). A gate now
holds the directory's lock (`.gate.lock` inside it, the owner's pid and start time beside it) for the whole run and
refuses a second gate of the tree by name — exit 4, no `LOOP-GATE:` line, and the lock left as it was found — the
rule the self-test suite already applies to itself (issue #295); a lock whose owner is gone is taken over with a
line saying whose it was. Having claimed the directory, it clears every `*.xml` the directory still holds before
its first step writes one, each tally it writes carries `run="<pid>"`, and the console names the directory and
that run (`LOOP-GATE-TALLY:`), so a reader copying the directory copies exactly the steps the gate ran.

**The run reads an item's gate evidence from that directory too.** The count the run records for an item — its
`read — <n>` line, the arm that refuses a report claiming a gate result, and the evidence a closure names — comes
from the `*.xml` files in `LOOP_GATE_TALLY_DIR` and from nothing else. It read every XML under any `test-results` path
in the worktree instead, so the number was the tree's own constant and the refusal could not fire anywhere this
repository can run: measured 2026-11-11 (issue #849), the tree tracked 24 such files before any item ran — an
archived change's `evidence/module-test-results/` and the gate-timings fixtures — `head -20` capped the reading at
20 for every item, and the run logs of 2026-11-07 (`.pi/issue-loop/`) print `gate · read — 20 test-results XML in the
tree` three times in one run — the third 76 s after item #90 was picked — and 13 times in the next. Two predicates
over one tree was the defect: the sweep before every worker removes `*/build/test-results`, which holds the tally
directory, while the reading matched `*test-results*`. An item that claims no gate and leaves no tally in that
directory carries no gate result at all — the field is empty rather than a count of something the tree already had —
and `tools/loop/report.sh` reads that empty field as the gate a caller is owed, so the item appears on the report's
`re-run the gate for #N` line — beside the change the record carries, because the line is owed only for an item that
had something to gate: a worker's `skipped` answer records no change, so naming that item asks for a gate that cannot
exist (issue #881). Measured 2026-11-11 (the owner's decision on #849, over the run of 11:37:08Z): four skipped items
carried `gate: "0 xml"` and none of them was named. Measured 2026-11-13T05:47:11Z (issue #881): the three items the
run recorded `skipped` — #860, #706, #861 — each carried an empty `change` and an empty `metrics.gate`; what that arm
read was the empty `change` and the empty `metrics.gate`, and not the steps.

A gate reads the profile beside its own engine — the tree whose paths it measures — and its log says which file that
was: `LOOP-GATE-PROFILE: <path>` is the first line of a gate that runs something, and a profile read from outside
that tree is named as pinned beside the one the engine ships. The run resolves its own configuration and keeps it
to itself, because a child works in the worktree and runs that tree's own engine. Measured 2026-10-23 finishing
#273 (issue #277): the run exported the profile of the project it was started in, so a change whose delta rewrote
`LOOP_GATE_COMPILED_PATTERNS` was gated by the rule it was replacing — the log named the compiled command first
where the tree's own profile owed five shell checks and no build, and it carried no pin at all, so the round-3
reviewer could only refuse the round and the repair was a hand-pinned re-run.

A child may pay for the full gate only the number of times the profile records: `tools/loop/gate.sh` leaves one
**record per full run it starts** beside the stream the child's adapter keeps (`<events>.gate-runs`), under the
`LOOP_CHILD_EVENTS` the run exports, and counts the records that carry the id of the session it is running in, so a
run that would exceed `LOOP_GATE_RUNS_MAX` is refused with exit `3` instead of run — it names every run already
started, names the bound, and prints `scoped: <command>` for every command the delta owes, which is `--plan`'s own
list, so the child is handed a scoped step rather than a third full round that repeats suites the first one already
passed. The count is the child's and not the item's because the session id is: the stream holds every child the item
has had, and the run's own phase split gives the gate child its first full run. The signal is produced by the run it
counts, and not read out of the stream's own tool calls: a command that *mentions* the gate's file — the `grep` and
`sed` a child working on the gate runs over it — cannot be told from one that runs it.
Measured 2026-11-03 over the archive's 227 items and 558 child sessions (`.pi/issue-loop/items/*/events.jsonl`,
durations from each `tool_execution_end`): the gate was started **910 times and spent 35.1 h** — 60 % of all tool
wall clock — 245 sessions ran it at all, and **117 of those (48 %) ran it three or more times** (#670 44 times in
174 turns, #116 39 times in 152). A full round is 600–1 100 s, so a 480-minute run could spend its budget on gate
rounds and never reach the review (issue #756).

The record names the tree the run measured, not only the child that paid for it: the gate prints
`LOOP-GATE-TREE: head=<commit> diff=<digest>` before its first step and writes the same identity into the record line
the count is read from, and the run writes it beside the diff a round is handed (`<diff>.identity`), so the reviewer's
third item compares two recorded values instead of reading timestamps. Both moments take one derivation,
`loop_change_identity`, over the paths the round's diff carries — the paths the run's base names plus every path git
does not track, less the generated trees `LOOP_REVIEW_EXCLUDE_PATHSPEC` leaves out, each with the hash of its
worktree content — never over `HEAD` or `git status`: the change child measures an uncommitted tree and the run
commits it before the diff is written, so a commit-shaped digest would make the ordinary flow read as a corrected
one, and a digest that took the change's own evidence would make the gate's own output read as the correction. What
falsifies the rule is one digest at the two moments: the gate's `diff=` and the `.identity`'s must be equal on a tree
nobody corrected (`gate#theGateAndTheRoundNameOneTree`), and a path outside the generated trees corrected after the
gate must move it (the same case, and `gate#aThirdFullRunInOneSessionIsRefused` for a correction made between two full
runs).

The change's own files are in that path set too — as the working tree holds them, tracked or gitignored, and under the
one name a change has before it is archived: `LOOP_CHANGE_SOURCE_DIR`, with the archive's date prefix
(`LOOP_CHANGE_ARCHIVE_PREFIX`) stripped from it, so the archive's move of a change nobody corrected is not a tree the
gate never saw (`gate#aMovedChangeNamesTheSameTree`). An open change is gitignored while its archived self is not, so
the two names otherwise differ by nothing but the move.

What that leaves is the order, and the order is the rule (issue #837): the change is **completed before the gate** —
its pointers checked by `tools/loop/evidence-check.sh`, its delta merged and its directory archived — by the process
that stands before the gate, and the tail that stands after it writes no path outside the change's `evidence/`, which
the round's diff leaves out anyway (`gate#theGateCompletesTheChangeBeforeTheGate`). A gate that does not pass restores
the change to its unarchived name before the run commits, because an archived change no gate passed is one the next
attempt would read as finished (`gate#aRedGateRestoresTheChangeToItsUnarchivedName`). Measured 2026-10-22 (issue #819): a change was archived with a gate its own round-2 corrections never ran —
§5.6 of `openspec/changes/archive/2026-10-22-fix-staging-leftover-discovered-as-map/tasks.md` claims a re-run, every
XML in that archive's `evidence/gate/` is stamped `12:23:41.923Z`–`12:26:30.823Z`, and the round-2 runs are stamped
`12:42:56.420Z` and `12:43:06.048Z`, so the corrected tree was never gated and no record in the tree could say so.

A change also names the guideline section its work was routed by, in one line — `LOOP-ROUTE:
guidelines/<doc>.md §<id>` — and `tools/loop/evidence-check.sh`'s C6 resolves that id against the ids the document's own
`## ` headings carry, reading those headings and never the document: `## 2a. Agent iteration protocol` is `§2a` and
`## §7a Running one item` is `§7a`, the two shapes this project writes. A section a document does not have is a FAIL
that prints the sections it does carry, which is the false pointer C1 already refuses for the migration's `§` table;
a change with no route line at all is a WARN until the project sets `LOOP_EVIDENCE_ROUTE` to `fail`, because the run
that first lands the rule works items whose reports were written before it (issue #974: of the items that wrote a
work report, 109 named a `§` and nothing in the tree could say whether that `§` existed).

The worker's skeleton states the same line where it is owed — in the phase step that picks the section and in the
report block the child ends with (`tools/loop/prompts/worker.md`), because prose was all it asked for and prose is
what 91 of those reports named — and the loop's own case runs the check over a project rather than over the tool's
fixtures: `check#aRouteSectionResolvesAgainstItsDocument` resolves a route in both heading shapes, refuses an id the
document does not carry with the sections it does carry, reads a paragraph that quotes the form as prose, and reads
the same change with no route line as a warning under `warn` and a failure under `fail` (issue #1081, records `974.1`
and `974.2`).

A suite the gate owes can narrow itself to the delta being measured: a profile's command may carry `{base}`, which
the gate replaces with the base it resolved, and the loop's self-test is run that way. Its cases declare the files
they can be affected by in the first line of their body (`# files: <token> …`, a token ending in `/` for a
directory), `tools/loop/tests/loop-selftest.sh --files <path> …` / `--from-git <base>` selects on that declaration, and a file
set that names no case is refused with exit 2 rather than read as an empty suite — the rule the mutation harness
has applied to its own records since #235. A caller handed a real delta asks a different question — does this delta
owe any case? — and its ordinary answer is no: most paths in this repository, application code and capability specs
among them, are declared by no case, because a case declares the engine scripts it can be reached through. That is
why the refusal has a third outcome beside it: `--allow-empty` is the caller saying it expects emptiness, and it is
answered with `LOOP-SELFTEST: no case declares the delta` beside the file set it read and the declared set it
selected against, nothing run and exit 0, so the step's log says which delta was covered by nothing rather than
saying nothing. The flag states the intersection and nothing else: without it, a path the tree has and no case
declares is the refusal it was, and CI's own step passes it (`--allow-empty --from-git <base>`, the pull request's
base else the pushed branch's `before`, the whole set when that value is the all-zeros SHA). A delta to the library, the profile or the driver itself
owes the whole set, and so does the archive: a case reaches behaviour through the scripts it starts, and only a
hand-run of all of them covers that. The case file is the one path whose own hunks are read instead of its name
(issue #917): a hunk inside one `case_<group>_<name>() {` … `^}` span owes that case, and a hunk no case body holds
— a shared helper, the top level — still owes the whole set, so a delta that adds two cases and rewrites nothing
stopped paying the whole suite to prove them (853 s, #890). Measured
2026-10-23 (issue #276): 190 cases and 723 s were owed for every
`tools/loop/**` gate run, a delta to `tools/loop/worktree.sh` alone is declared by 31 of them, and a delta to
`tools/loop/run.sh` by 110 — the end-to-end `run#*` cases are the half that cannot narrow. Measured the same day:
the declaration was generated once from the case bodies and is kept honest by
`driver#everyCaseDeclaresTheFilesItCanReach`, which reads every body and refuses a declaration narrower than the
case it describes.

The declared set and the arm table are the index's, in `tools/loop/tests/loop-case-index.sh`, sourced from the top of
each cases file the profile names (issue #1108): the registration guard reads the arms from every file, and the two
regions a case-adding change must read are that file's whole text rather than the suite's, so a delta to it owes the
whole suite exactly as a delta to a cases file does — `loop_case_core_files` names it and `tools/loop/layout.tsv` bounds
it, which is what keeps the index from growing back into a file nobody can read. The rows stay declared once there: the
file a split moved out asks for its group (`loop_shell_cases_moved`) and the file that stayed asks for the others
(`loop_shell_cases_kept`), so no cases file spells a row a second time.

That case is the suite's cheapest and was, until 2026-11-06, reachable only through the suite's most expensive command
(issue #792): a delta that wrote a declaration owed `tools/loop/tests/loop-selftest.sh --from-git <base>` and nothing cheaper, so
#790's attempt passed the 11 cases its own `--case` selection owed and was refused by the one case that reads a
declaration twelve minutes into its gate — `1 of 320 cases failed`, reported by `tools/loop/tests/loop-selftest.sh --from-git
528d8e2a` (435 s) after `./gradlew test` (285 s) — over one path token missing from a comment, and the attempt was
recorded `blocked` with nothing archived. The profile's `LOOP_GATE_FIRST_STEPS` has the suite map's `<glob>|<command>`
shape and the gate reads it before the build and before every suite, so a cases file of the suite's set — the three
files `LOOP_CASE_FILES` names since `run#` and `report#` moved into `tools/loop/tests/cases/` (issue #1129), and any
`*.sh` under that directory (issue #1104) —
owes `tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach` first. The child's own step is written the other
way round: `tools/loop/prompts/worker.md` is an engine template, so it sends the child to the plan's first line and
names neither this case nor this command — a project value in the template would arrive in another project's child
and order it to run a case that project does not have — because the order saves the gate's tail and only the child's
step saves the attempt. Measured on `528d8e2a`: the case alone is 10 s.

A **cases file's** bodies are the lines its own shell runs. A `case_<group>_<Name>() {` line that a here-document a
body writes, or a quoted assignment, holds is the text of a nested suite the fixture writes, not a body of the file,
and a tool that scans a cases file SHALL skip it — in the list it prints and in the pass that moves a group, which are
one scan and not two, so an id the tool prints is an id a move can reach. Measured 2026-11-30 on `5aa960b1` (issue
#1137): `tools/loop/tests/split-cases.sh --list` printed **613** ids, **603** of them distinct, where
`tools/loop/tests/loop-selftest.sh --list` declares **594**, and the tool's own duplicate check refused every move on
this tree — while a replica of the pass that selected all 23 groups cut **17** `case_` lines out of the strings that
write them. `driver#aFixturesTextIsNotACaseBody` reads this rule.

A **moved group's declaration** is read from the file that received the bodies, never from the pass that wrote them.
The `awk` pass ends a body on the line `}`, so a body that closes on a shorter line — `  :; }` — leaves the pass inside
it, and the lines that follow, the next group's bodies among them, land in the same file. A declaration printed from the
pass's own row log then names one row for a file that holds three bodies: the suite selects one of them, and the move
exits 0 over a file it cannot select from (issue #1138). `tools/loop/tests/split-cases.sh` SHALL print each group
file's `loop_shell_cases` from that file's own `^case_<group>_<Name>() {` lines, in file order, SHALL drop the moved
rows from the index's declared set from that same reading, and SHALL read a written file's declaration back and refuse
a file whose rows are not the bodies it holds — restoring what it wrote, and naming the file, its rows and its ids.
`driver#theCasesMoveWithoutARead` reads this rule.

Which child runs a selection is one rule, and until issue #816 both prompts left it to be inferred: the change child
was told the measuring block "runs none of them" while the round before its gate refused the checks no log carried,
so the child ran the gate's own selection to satisfy the round and the gate ran it again. The split is stated in two
places and owned here. The `LOOP-MEASURE-CHECK` lines the block prints are the **gate's** selection — the child that
runs the gate once, or the change child's own last phase when the gate is not deferred — and the change child's own
selection is the named red case plus the cases its delta's declaration reaches; every other check it cites from the
block and does not run — the check that stands in for a delta compiling nothing, and the number the round after it
asks the record to carry, stay the child's own. `tools/loop/prompts/worker.md` states that beside the sentence that the block runs no check,
and `tools/loop/prompts/pre-gate-review.md` tells the round before the gate that a check the gate will run is graded
on the block's check line and never `UNPROVEN` for want of a log the change child did not produce — the refusal that
sent item #798's child to run `tools/loop/tests/loop-selftest.sh --case run#*` (129 cases, 219.93 s) and `--from-git fca2c857`
(349 cases, 446.01 s) inside its own session, after which its gate child ran both again (`items/798/scoped-run-group.log:394-395`,
`items/798/scoped-from-git.log`; the refusal is `items/798/pre-gate-review.md:83`). Two cases hold the
rule: `prompt#theChangeChildCitesTheMeasureBlockAndRunsNoSuite` in `tools/loop/tests/loop-cases.sh` and its sibling
`prompt#thePreGateRoundRefusesOnlyWhatTheGateCannotSettle`.

The suite runs its cases in a bounded pool rather than one after another (issue #260). A case owns a throwaway
repository, a scratch tree under the suite's root and a process group of its own, and shares nothing but the
read-only engine, so the serialization bought nothing and cost the sum of every case. Measured 2026-10-25 with
`time bash tools/loop/tests/loop-selftest.sh` (the groups with `--group <name> --jobs 1` against `--group <name>`; the wrapper's
output is transcribed in `openspec/changes/archive/2026-10-25-fix-loop-selftest-case-pool/proposal.md`, and no log
holds it) on 221 cases: 4 min 24 s at 439 % CPU for the whole suite, against 1 min 0 s for `state`'s 18 cases run
one at a time and 21 s for the same 18 pooled, and 1 min 8 s against 20 s for `worktree`'s 18. A case is handed a
scratch root of its own (`LOOP_CASE_TMP`, the directory `scratch()` creates the case's trees under) and ends with it:
its process group is signalled, and the processes standing in its own root are swept, before its slot is handed to the
next case — which is why the exit trap's `/proc` sweep, one pass over every process and 0,83 s on a host of 664, is
made per case and not per suite. The worker count is `--jobs` on the invocation, else `LOOP_SELFTEST_JOBS` in the
profile, else the host's CPU count; the `PASS`/`FAIL` line per case, the counts, the summary and the exit status are unchanged.

A case that shares nothing but the engine still shares **the profile's bounds**, and a bound is not a read-only
input: the run ends the item's first worker at the context checkpoint once it has work in the tree and continues it in
a child of its own (issue #856), so a case that counts the children a phase started and stages a stream above the
checkpoint counts the split's timing and not the phase's — green alone, red under the pool, on one tree at one commit
(issue #1023: `expected '2', got '3'` in item #1018's gate, `539/539` green on the same tree afterwards). A case
whose count a bound can decide therefore records that bound in a profile copy of its own and exports `LOOP_CONF`
(`tools/loop/run.sh:90`) — the way the context-bound cases record the bound they enforce — and it asserts the children
by **name**, the prompt each one was handed: `worker-prompt-continuation.md` in that list says which bound fired, and
`got '3'` says only that something did.

The suite's wall clock was the runner's core count and nothing the suite did could shorten it, so the pipeline runs it
as **legs** (issue #781): `.github/workflows/build.yml`'s `loop-suite` job is a matrix of three, `fail-fast: false`,
and a leg is the driver invoked once per group of its own selection — `run` (114 cases),
`prescreen gate state worktree report driver` (138) and the remaining thirteen groups (62) — on its own
`ubuntu-24.04` runner with `contents: read` and no SDK. The driver's `--group` stayed a single value: a leg loops over
its groups in one step, so its log carries one summary per invocation and each names its own selection. A leg owes
what any invocation of the suite owes — its summary counts its cases against the declared set, so a leg that silently
covered less is visible in its own log, and the leg's exit status is a verdict of the run, so one red leg reddens the
run exactly as one red case did when the suite was one step — and the whole set is still owed before a change that
owns `tools/loop/**` is archived: a leg bounds what a push that owes the suite pays, it does not narrow what the
archive owes. A leg needs no pair of its own in the profile's suite map: it runs the driver the map already carries,
narrowed by a selection that runs fewer of that entry's cases, and `gate#theMapCoversEveryPipelineStep` strips the
`--group <selection>` from both sides before it compares (`guidelines/Build.md` §3). Measured 2026-11-05 (issue
#781): `bash tools/loop/tests/loop-selftest.sh --list | cut -d'#' -f1 | sort | uniq -c` counts the three selections above, and
on 2026-11-04 the whole set at `--jobs 4` took 469 s on a 16-core host with `--group run` 261 s of them (56 %),
against the 17 min 15 s the same set spends as one step on a four-core runner (run 41810844107); the three legs
of the first green dispatch (2026-11-05, run 42094414229) took 361 s, 416 s and 107 s, so the suite's wall clock in
the pipeline is the slowest leg's 6 min 56 s rather than the 17 min 15 s the one step spent.

The suite states what it cost, and that figure is what a case is priced against (issue #782). Before this the summary
named its case count, its JDK feature and its selection and nothing about time: a case's start was recorded only to
stop its bound's watcher and was cleared when the case ended, so a group's cost existed only as the difference
between two step durations a person read in the CI log. Now every invocation that prints a summary prints one line per
group it executed — that group's case count and the sum of its cases' own elapsed times — and its summary line carries
the selection's own wall clock beside the counts and the selection:
`loop-selftest: state 24 cases 39.47 s` and `loop-selftest: all 24 cases passed (JDK 27, offline, no token, no
sandbox) — 54.96 s, selection: --group state` (measured 2026-11-06 at base `0fb7a80`, `--group state --jobs 1`). A
group's figure is a sum where the selection's is a wall clock, so the two differ by the pool's parallelism — `driver`
paid 98.87 s of case time in 32.28 s of wall clock at `--jobs 4` the same day — and neither is compared with a stored
number: a baseline's disagreement is a disagreement about the host, not a verdict on the change. `--times` adds the
figure to a `PASS` line when it is asked for and never otherwise, because the mutation harness and the leftovers cases
invoke the driver with one named `--case` and parse what that shape prints.

**Read a group's cost before adding a case to it**, and price a trim against what a case costs and not against what its
fixture looks like it costs: the three groups the plan blamed for paying a prepared project per case (`state` 24,
`report` 20, `prescreen` 30 — 74 cases, 101.97 s of case time, 1.38 s a case) pay 13 ms of that for
`new_project` — 0.8–1.2 % of a case — so a merge of all 74 into one per fixture would have saved 0.95 s of their
101.97 s. The measurement is
`openspec/changes/archive/2026-11-06-loop-suite-cost-is-reported/evidence/trim.txt`, and the report is what
lets a later trim aim at the group that pays.

One tree runs one suite at a time: two suites in one scratch root redden a different set of cases each run, so a
red gate can belong to the neighbour rather than to the change under test. The driver holds a lease in the root the
tree resolved — a second invocation that may run more than one case is refused with exit 2, naming the rule, the
lock's owner and the moment it took it; a lease whose owner is not running any more is taken over and named in one
line — and an invocation that runs no case (`--list`, `--case-files`) or exactly one named case takes none, which is
the mutation harness's shape and the shape a case's own nested suite uses; refusing those would make a mutation run
read a refusal as a mutation it noticed. The lease is a suite's and not a case's: a suite holds it while its cases
run at once, and a case never takes one — a nested suite a case starts resolves the scratch root its own profile
names, which is what keeps the two leases apart. The lease is re-covered after a `kill -9` that leaves it behind, but a pid
the kernel has since given to another process refuses that tree until the process exits, and the refusal prints the
removal. Two worktrees of one repository are one repository and two scratch roots and are not refused, so what two
suites in different trees cost each other is the host's load — measured 2026-10-24, issue #295, where the pair whose
failing sets moved was a change worktree and a detached control worktree: the pair this lease does not cover.

**A case that asserts what a bound keeps asks a fixture that bound leaves room for.** A case whose assertion is a
token inside a tool's answer is a case about the window, so the fixture it asks must leave that token inside the
window — and when the token is the work package's head, the phase it asks matters, because the checklist printed
before the package is that phase's own section of its prompt and one phase's section can be most of the bound. A token
the window cannot reach is a fixture its own bound contradicts, and it reddens the suite for every item the engine
gates (issue #915, `phase#aResultOverTheBoundIsCutAndNamed`). What gives way when the state alone fills the bound is a
decision about the answer's shape and not a case's to make.

**A tracked path no glob names is red, and not owed nothing.** A delta's steps are selected from the paths it touched,
so the profile's globs are the whole of what the gate can measure: a path no `<glob>|<command>` pair and no
compiled-pattern names owes no step, and an empty step list is answered `nothing owed` in **green** — the same green
a measured delta prints, which is how 97 of 13 801 tracked paths came to be gated by nothing. The table had no
counterpart to the invariant `tools/check-rule-routes.sh` enforces for documentation, and `LOOP_GATE_FIRST_STEPS`'s
`*` pair is what closes the empty branch: a step owed by every path means no delta with a tracked path can owe
nothing. `tools/check-gate-coverage.sh` SHALL read the profile's three lists and `tools/gate-coverage-allow.txt`
without executing the profile, match with the gate's own rule (`matches` in `tools/loop/gate.sh`), print every path
neither names as `LOOP-GATE-COVERAGE-UNNAMED: <path>` and exit 1; a row with no reason and an absent allowlist SHALL
each be refused with exit 2, because a refusal is not a pass. Every allowlist row carries its reason, `tools/` and the
repository root are rowed by exact path so a new tool is a question rather than a silent member of a family, and a
path added under an allowlisted family is read as a decision someone wrote down. `gate#aPathNoGlobNamesIsRedNotGreen`
reads this rule.


**A structural check is measured over the merge the request will build.** A step whose subject is a comparison
between two files — the figures a routing row states against the sections it names, the rule-routes table against
the guidelines, an engine file's length against its recorded bound — SHALL run over a trial merge of the base
branch's current commit into a throwaway copy of the item's worktree, never the item's own tree alone (issue
#1434). A base that has moved since the item's base is the tree CI merges; a check green on the branch and red on
the request is one the gate did not measure. The profile names those commands in `LOOP_GATE_MERGED_STEPS`; the
trial merge costs one merge and is discarded with the gate, and the suites are never merged.

## §7d Refusals, records and the landing

What it does with a child that never started: a status alone cannot tell a child whose argv the environment
refused from one that worked the item and failed, so the run reads the item's own evidence instead — a worker
that wrote no verdict line and left the tree at the base commit never read the item, **whatever status it ended
with**. The status is not the test: an adapter that refuses the child's argv leaves exit 1 and a complaint, and a
provider that refuses every request leaves exit 0 and a 0-byte answer (measured 2026-11-01T23:30:01Z, issue #742:
two items left a 0-byte `worker-report.md` with every `turn_end` event on `stopReason: error`, were recorded
`blocked` on "reported success but the tree is still at the base commit" and escalated, and the run stopped on two
consecutive blocked items 121 s into a 360-minute budget). That is the run's fault, recorded once as its own stop
reason and naming the status, the size of the answer and the child's own last line: no item record is written,
nothing is escalated, the in-progress mark comes off and the item stays exactly as its owner set it. The shape is
also read for what it can say about *why* the answer was empty: a provider that refuses every call leaves its
refusal in the child's own event stream and nowhere else, and the stop names the provider, the model and the
refusal it returned (issue #828), so a person reading the record tells a refused provider from a child that broke
without `jq` over a machine-local stream — the reading that had #85's own refusal taken for the item's failure.
Measured 2026-10-20: both children of that run died in under 4 s with the same 35-byte complaint, the run
recorded two items `blocked`, escalated both, and stopped on "two consecutive items ended blocked" 3 minutes
into an 8 h budget — two questions nobody had asked, and two of its three decision slots (#212). A child the run ended
itself, and one that left work behind, stay blocked items: the first carries its own transcript line and no
commit, the second its branch, which is what a later pass escalates.

A block whose class is a fault of the run's own child asks nobody anything (issue #961). `child-failed` (a child that
exited short of a bound, or a phase that answered nothing), `uncommitted` (a report whose claim the tree does not
carry) and `unverified` (a gate result the tally does not hold) say nothing about the item, so the item is recorded
`cut` with that class and the next run starts it again: no `agent/needs-decision` label, no comment and no queue
entry, which is the decision slot such a block used to spend on "retry the item, or abandon it" — a fork the item
never posed. The classes that name a finding about the item — `outside-write`, `refused`, `unmergeable`,
`child-blocked` — stay blocks and are still escalated, and `state.sh done` refuses one of them beside a `cut`, because a
record that says `cut` and `refused` in two fields says two contradictory things.

A transient failure is retried before it is a stop (issue #752). The stop above is the run's own, but the run used to
read it as a statement about the window and end there, and a refusal whose cause is outside the item — a provider that
refuses every request, an adapter that refuses the child's argv, a lock, a transient refusal — is not a verdict about
the item. The engine now spends a recorded, capped retry on the class before it stops: `LOOP_RETRY_MAX` is the cap and
`LOOP_RETRY_DELAYS` is one delay per retry (`30 120 300` here), read once per run, and the retry re-runs the item from
the queue — the prompt is rendered again and the branch is reused, and the failed attempt recorded nothing, so the
retry has the same work package the first attempt had. The run names each attempt, the delay it waited and the keys it
read in the line it prints and in the stop reason it leaves behind, and `report.sh` prints that reason as it prints
every stop. The cap is the point: `LOOP_RETRY_MAX=0` is a project that records no retry, the run's `state.sh` stops
(item cap, deadline, empty queue, the floor) stay final because they are verdicts about the run's budget, and a class
that fails the cap is an answer about the run. Measured over the archived runs in `.pi/issue-loop/` (issue #752): 9
ended on two consecutive blocked items, 3 of them on items that failed in 3–19 s, 9 on `worktree is not clean`, 4
within 4 minutes of starting, and 3 on `gh could not read #N`; the first attempt of the night of 2026-11-01→02 stopped
125 s into a 360-minute budget (`.pi/issue-loop/runs/2026-11-01T23:30:01Z.json`: 360 min, stop "two consecutive items
ended blocked", #740 and #739 both blocked). The cases are `run#aChildThatNeverStartedIsRetriedBeforeTheRunStops` and
`run#theRetryCapIsSpentAndTheRunStops`, and `tools/loop/tests/loop-mutations.sh` 264.1 and 264.2 the records that keep them.

The budget has a second class: an answer of 0 bytes (issue #882). Measured 2026-11-14, a continuation child exited 0
with a 0-byte report over a tree that already carried the item's work, no arm read it — the child-that-never-started
arm asks its question only while HEAD is still the base — and the item was recorded `blocked` with 14.5 Mtok of its
work left behind. The empty answer is now read wherever the tree stands: a final report that exists, is 0 bytes and
carries no verdict, `LOOP-TIMEOUT` or `LOOP-DEADLINE` spends one entry of the same `LOOP_RETRY_MAX` and re-runs the
**same** child with the **same** prompt in place, because a re-pick from the queue would read the branch's work as an
unfinished attempt instead of asking the question again; the class is named `answer-empty` in the line the run prints
and in the step the item's record carries, and a second empty answer is the run's stop with both attempts and their
byte counts in the note. A report that carries a verdict of its own is never re-run, and a run whose budget is off
keeps the outcome its evidence earns. The case is `run#anEmptyAnswerOverWorkIsRetriedBeforeTheStop` and
`tools/loop/tests/loop-mutations.sh` 882.2 the record that keeps it.

What it does with a phase that answers nothing: a phase's report is that phase's **answer**, not optional text
beside it, and the reading is taken where the phase ends. The gate child is a phase of its own (#758), and a child
that exits 0 and leaves a report with no closing line (`LOOP-GATE`, or the `LOOP-VERDICT` an older-shaped report
carries) has answered nothing: `tail_after_gate` finds no gate line and starts no tail, so without this reading the
item is decided from the empty file — whose verdict is neither `skipped` nor `blocked` and whose change claim is
empty beside a commit the change child did make — and the reason a person reads is the arm that names the item's own
tree, "reported success but no archived change appears in the run's diff" (measured 2026-11-06, issue #810: item
#755, exit 0, a 0-byte `worker-gate-report.md`, 11 m 49 s and 13.0 Mtok charged — figures from #755's tracker text
and the run's state record — over a branch that carries a
commit). The rule the review rounds already follow (#224) is asked of the phase: the answer is read for
completeness — the file, the newline the adapter prints after every answer, the closing line the prompt asks for
last — an answer that is not one is asked once more with the same contract, and the second silence records the
phase `fail` with the note `exit 0 and no report`, starts no tail, and blocks the item with a reason that names the
phase. A child the run itself ended is not retried: it never returns 0 (`LOOP_CHILD_TIMEOUT`,
`tools/loop/lib.sh:27`), so the retry's exit-status guard leaves it as it stands, and a report that carries the
`LOOP-TIMEOUT` or `LOOP-DEADLINE` line is excluded from the reading for the same reason — a retry would spend the
bound again.

The **change** child's silence is the one phase failure with a second chance of its own (issue #970). #827's arm is
right that an empty report is no verdict, and the run's answer to it was to end the item where it stood — measured
2026-11-18: #892 spent 2 166 s and 6.29 Mtok, its `worker-report.md` was 0 B with status 0 while a finished diagnosis
stood beside it as `evidence-diagnosis.md`, and the item blocked `child-failed` with no gate verdict at all (`child-
failed`/`child-blocked` is the archive's largest stop class: 5 of 18 items over 8 archived states). The phase is now
asked **once more** from the checkpoint prompt (`tools/loop/prompts/worker-continuation.md`, which already names the
tree, the leftover, the item's own ledger of what its children read and what is owed), written to
`worker-prompt-retry.md` and read from `worker-report-retry.md`; the
item records `worker-answer-retry` beside its other steps and the trend line prints how many items were asked twice.
The guards are #827's own: the child exited 0 (a child the run ended returns `LOOP_CHILD_TIMEOUT`, #224), no project
write the run can place decided the item (#800), `LOOP_RETRY_MAX` records at least one retry (#752), and the tree
carries work — a HEAD at the run's base beside a clean status is the shape a provider that refused every call leaves,
and it keeps the item-level retry that re-renders the first prompt — so a report the second asking also leaves silent
blocks the item with the attempt count in its reason, and a project that records `0` retries keeps the block #827
wrote. The cases are `run#aPhaseThatWroteNothingIsAskedOnceMore` and
`run#aChildTheRunEndedIsNotAskedAgain`, and `tools/loop/tests/loop-mutations.sh` 970.1 the record that keeps the first.

The work that silent round left is written to the item's own patch and the working copy is then cleared, on the one
arm that ends on the silence and before either the retried start or the stop (issue #1237): the retried child is
started on a tree carrying none of the round's own work, and a stop on the second silence leaves the next run a tree
its start accepts, instead of the six staged paths of 2026-12-06 that refused every round from 11:28 until a person
reset the tree. A record this run already wrote is not written twice, and a discard that cannot make the tree clean
names itself (`reset-cannot-discard`) and ends the arm there. The case is
`run#aRoundThatAnsweredNothingTwiceLeavesACleanTree` and `tools/loop/tests/loop-mutations.sh` 1237.1 the record that
keeps it.

What it does with an item the tracker does not answer for: nothing is decided about that item, so nothing ends the
run on it. The read is the seam's own — `tools/loop/lib.sh` sources `tools/issues/lib.sh`, so what reaches the run is
the failure the seam handed back: a refusal it passes through without retrying, or a transport failure it retried and
reported as `tracker-unreachable` — and the run then records the item `blocked` with the verdict `unreadable` and the
CLI's own words, and the queue moves to the next candidate. Such a record spends no place in the refusal streak
`next` reads — the count the engine is given (`LOOP_REFUSAL_STREAK_STOP`, `tools/loop/loop.conf:132`; 4 in this tree)
and not a pair (issue #804) — because the item started no child and so reached none of the gate, the provider and the
tree that streak predicts (issue #982). A tracker that answers nothing therefore walks the queue at one failed read and
0 tokens an item and ends on `queue empty`, its records naming the outage, instead of ending on a count a child's own
failure can complete: the 480-minute run of 2026-11-06 lost the 108 minutes and 69 item slots it had left
(`.pi/issue-loop/runs/2026-11-06T21:19:06Z.json`: 480 min
budget − 372 min elapsed, 21:19:06Z → 03:31:27Z, = 108 min; 80 item slots − 11 recorded = 69) (#808), and the run of
2026-11-20T09:58:14Z → 17:19:36Z stopped after 441 of its 720 minutes with 86 item slots and 279 minutes unspent, three
of the four records in its streak an outage (`#918`, `#943`, `#945`, each `verdict: unreadable`, 0 s and 0 tokens)
(#982). The case is `run#anUnreadableItemIsNotTheEndOfTheRun` for the record and `state#anUnreadableTrackerIsNoRefusal`
for the streak, and `tools/loop/tests/loop-mutations.sh` 100.1 and 982.1 the records that keep them.

A run one of the traps it installs ended records that signal as its own stop: `HUP` is trapped beside `INT` and
`TERM` — a terminal or a harness that goes away sends it — and the trap writes `interrupted by SIG<NAME>` into the
run's record before the in-progress mark comes off and before the lock is released. 50 of the 105 runs
this repository has archived record no stop, 18 of them having worked items, so a third of the loop's own history has
no cause, and an item a run left in progress is the one thing a person has to find by hand before the queue can take
it again (#755). The item's own record is the one it always was — `blocked`, with "interrupted by a signal" — and the
cases are `run#interruptedRunEndsTheChildItStarted` and `run#aHupEndedRunRecordsItsStopAndUnpicksItsItem`.

What it does with a tree the child claims and did not commit: the reading that needs no child at all is the item's
HEAD against the run's base, so it is taken where the run itself makes the commit — the child the gate is deferred to
stops at the diff, the run commits that tree and reads the HEAD it just made, and a HEAD still at the base ends the
item there (`tools/loop/run.sh:2075`). Nothing follows that reading: the reviewer and the gate child are already
guarded on the same HEAD, the tail is guarded on it too, and the item is recorded `blocked` on "reported success but
the tree is still at the base commit — nothing was committed" — the reason the outcome block's own arm writes as
well, so the two sites carry one sentence and not two readings. It is not the never-started stop above: a child that
answered the diff marker did read the item, and its own claim is what says so. Measured 2026-11-06 (issue #797):
eight records over the archive carried that reason, each read after every child of its item had been paid for
(1 915 s for #260, 1 422 s for #319, 916 s for #721), and with the gate deferred the same tree beside an answer that
claims a diff left no item record at all — the tail's empty answer was read as "the child could not start".
`run#anEmptyTreeIsRefusedBeforeTheGateChild` is the case, and `tools/loop/tests/loop-mutations.sh` 91.1 the record that
keeps it.

What that reason says when the work went to the caller's tree (issue #983): both arms above, and the run's own
"could not start" stop, append one clause built from the reading the item already holds —
`item_outside_write_clause` reads `worker_write_note`, then the gate child's and the tail child's, and answers
`the run nevertheless recorded a difference in the project's own tree while that child ran: if that difference is this
item's work it is in the caller's tree and not on the item's branch — <the paths>`. It is a qualification and never a
replacement: the arm's own sentence stays, and an item whose record carries no reading gets an empty clause and keeps
exactly what it wrote before. The clause is conditional because the reading it names is usually the one the run
declined to place — `attributed=none` is what item #894's own record carries, and a peer session writes the same tree,
which is the judgement the requirement "A difference the run cannot attribute does not decide the item" owns — so the
sentence says where the work is *if* the difference is this item's, and never that the child wrote it. Measured
2026-11-20 (issue #983): item #894 of the run 09:58:14Z→17:19:36Z ended `blocked` / `uncommitted` on the bare sentence
after 3.27 Mtok and 69 turns, while nine of its paths stood in the caller's tree and nothing named them as an item's
work. Cases `run#anEmptyTreeWithAnOutsideWriteNamesThePaths` and `run#childClaimWithoutCommitIsACut`, record 983.1.

Which reading each site reads (issue #991): the two arms above name no child in their sentence, so they read that order.
The run's own stop names one — "the child could not start — the $last_child exited …" — and its clause is the reading
that child's own `run_child` took, because a reading taken around an earlier child would be reported under the words
"while that child ran" against a child it says nothing about. That reading may be empty while an earlier child's is
not, and then the stop writes no clause at all rather than another child's difference in its name. Cases
`run#aStopThatNamesAChildReadsThatChildsOwnWrite` and `run#aStopWhoseChildWroteNothingGetsNoClause`, records 991.1 and
991.2; the arm reaches them only over a tree at the run's base with no verdict line and the retry budget spent, which
is why the cases stage that shape rather than a worked item.

What it does with a start the worktree refuses: a tree that is not clean is the *previous* item's unfinished work
— `start-item` refuses it, because committing over it would attribute two changes to one branch — so the run
attributes the refusal before it ends on it. The copy of the change that a start itself placed in the worktree
(`copy_named_change`, `tools/loop/worktree.sh:257`) is not that dirt: when the start names a change with
`--change`, the dirty-tree reading leaves the paths under `$LOOP_CHANGE_SOURCE_DIR/<change>` to the copy, so a
retry of the same item does not refuse the tree the run itself made, and the refusal names only the paths beside
it (issue #1532; case `run#theItemsOwnChangeCopyIsNotDirt`). The worktree's own branch marker names the item whose branch the tree
is on, which is the reading the start-time pre-flight already makes, and that item is recorded `blocked` with the
leftovers and escalated, exactly as that pre-flight records it; the stop reason names the item and the files it
found, not the refusal's first line. The candidate that could not start is neither recorded nor escalated:
nothing was done to it, so it stands in the queue as its owner set it. The run then stops, and continuing is not
an alternative it has — the tree is still dirty and nothing is discarded without `--reset-worktree`, so every
later candidate would be refused the same way and one cause would leave one blocked item per candidate. That
argument is about dirt the run did not make. Dirt it *did* make it discards and carries on from: a child this run
ended at its cap left the tree dirty and `keep_leftovers` wrote that work to the item's own patch, so the record the
refusal protects is in place beside the tree — the run discards the tree with the same verbs `--reset-worktree`
runs, says which item's work it discarded and where the patch is, and retries the start once. Those verbs restore
the write bit on the paths they discard before git is asked to remove them: a directory a case's own scratch left at
`0555` cannot be emptied, so the clean would refuse on a leftover no item owns and the run would end on it
(issue #1152). A retry refused again
stops the run with that refusal's own reason — the dirt the run itself removed is not what the stop names — and it
does not write the item's patch again, because the tree it would read is the one it just discarded. While
this happens one item keeps one record: a second account of an item the run already recorded joins the note that
record has, because the report's four tallies, its budget-left figure and the "two consecutive items ended
blocked" stop condition are all derived from the same list of records. What the later account may write is the note
and the escalation label and nothing else: the first record's `result`, `verdict` and metrics stand
(`tools/loop/state.sh:443`–`446`), so an item that ended `done` is not turned into a `blocked` one by the leftovers
found later — the stop reason is what names that item, and the tally that counts it stays the first account's.
Measured 2026-10-23: the run stopped 166
minutes into an 8 h budget with `the item could not be started: loop: the worktree is not clean — refusing to
start #270:`, 7 eligible items unworked, the leftovers attributed to nothing and #270 carrying no state entry at
all (#284). Measured 2026-10-26 the other way: #310 was ended at its cap at 08:08:45Z and its patch written at
08:08:38Z, the start of #309 was refused at 08:09:04Z and the run stopped having spent 166 of its 400 minutes —
234 minutes and the queued item unspent, for work that was green and archived (#664).

The distinction the refusal needs is therefore not "dirty tree" but "work nothing records" (measured 2026-11-10).
An item **this run has recorded** is not another item's work: the run writes its leftovers to that item's patch and
discards the tree, and the start is retried, while an owner this run has not recorded keeps today's path to the end
— escalate, record `blocked`, stop naming the item and the files. Measured on the run of 2026-11-10T08:19:24Z: #807
was recorded at 11:27:56Z and the start of #100 was refused 3 s later over #807's own leftovers, so the run stopped
at 11:58Z having spent 218 of its 480 minutes. Over the archive ten runs ended on this refusal and **five** of them
had leftovers belonging to an item they had recorded themselves — 433, 117, 299, 234, 354 and 262 minutes unspent,
**1 699** in all, which is the largest waste this tree has paid for a distinction it did not make.

The run owes the commits it makes an identity: it is the login the run's own gate preflight resolved (the
identity that authorises it), as that login's noreply address — never the machine's `~/.gitconfig` and never
an invented one, because a fresh container or CI runner has neither and the item would block on its own
commit (`fix-loop-git-identity`, issue #167).

A close over a gate that did not pass is a judgement, and the record keeps it as one: the item may still close when
the red belongs to work the change does not touch, and then the clause it was waived with is `metrics.gateWaived`
beside the tally it waived, with the suite it names in `metrics.gateWaivedSuite`. The clause is not optional and not
prose. A tally carrying a nonzero `failures=` or `errors=` is a gate that did not pass (`gate_tally_state` in
`tools/loop/lib.sh`), and a close over it without the clause is refused twice: `tools/loop/state.sh done` will not
record it, and `tools/loop/run.sh` turns the outcome into `blocked` before it merges the branch or tells the tracker
the item closed — so the judgement is never lost between the child that made it and the record. The report counts
them: its `waived:` line prints the waived closes out of the run's closed items with each suite and its count,
because the same flake waived twice in one run and counted zero times is evidence that fixes nothing. Measured
2026-11-06: 3 of the 7 items one run closed carried `errors=1` or `failures=1` beside `verdict: closed`, each waived
in the prose of its closing child's transcript — "file untouched by this diff", "green in the automotive run" —
and the report counted all seven alike (#811). The cases are
`state#aCloseOverARedGateWithoutAWaiverIsRefused`, `state#aCloseOverARedGateRecordsWhyItWasWaived` and
`run#aCloseOverARedGateIsWaivedOrBlocked`; the mutations are `tools/loop/tests/loop-mutations.sh` 98.1–98.3.

The branch is the whole of an item's fix until the base has it, so the run merges the branch it committed
before it closes the item: the branch's commits are fast-forwarded onto the base the run recorded, the base
advances to that merge, and the closure names the branch. A merge the run cannot take — the project tree the
base branch is checked out in is not clean, or the branch does not descend from the recorded base — blocks the
item with its branch as the evidence rather than closing it, because `status/fixed-by` and "the fix is in the
tree" have to be one claim: measured 2026-10-20, a run closed #201 with its two commits still on
`fix/issue-201-…` and the base at the run's base, and a person fast-forwarded `main` 35 minutes later (#229).
What the dirt *is* decides it (issue #862): the run hands the merge the readings its children took of that tree, so a
difference one of them placed in a process of its own tree refuses the merge, and a difference it placed nowhere is
recorded with the paths it changed and merged over — issue #862's count: 5 of the 145 archived states carry
`stopReason: unmergeable` for a path no child of the run was ever tied to, and one of them (#859) had already written
`attributed=none` into the transcript of the item it then dropped. The cases are
`run#mergesOverADifferenceItCannotPlace`, `run#anAdoptionLandsOverADifferenceItCannotPlace` and
`worktree#theLandingDecidesByTheReadingItIsHanded`; the mutation is `tools/loop/tests/loop-mutations.sh` 58.2.

**A refused landing is a record, and no report re-reads the note to find it** (issue #883). The landing step keeps two
values when it refuses — the branch it asked the merge for, and the paths the refusal printed after `onto the base:`
(`git status --porcelain` lines, leading space and all) — and the arm that blocks the item hands both to `state.sh done`
as `--merge-refused-branch` and one `--merge-refused-path` per path. The item then carries
`mergeRefused: {branch, paths}` beside `merged: {branch, commits, evidence, sha}`; a state written before the field
existed carries no key, and an item whose landing was never refused carries `null`. The two halves are one fact, so the
refusals keep them together: a path with no branch is refused, and a branch is accepted only on an item whose
`stopReason` is `unmergeable` — a landing that happened is `merged` and no refusal. `report.sh` prints the landing from
that field, because the note the block quotes is prose the run composed and a reader that re-parsed it can print a
branch and a path list the run never recorded: a state written before the field existed still falls back to the note,
and its line then says the branch and the paths are re-derived rather than read (the note holds those newlines as `\n`,
so the fallback converts them before it takes the lines). The cases are
`report#theRefusedLandingIsReadFromTheRecord` and `report#anUnmergeableItemNamesItsLanding` — the record's reading
ends — and `worktree#theRefusalNamesThePathsTheRecordCarries`, which drives the landing step's own merge attempt
through a real refusal and prints each path the record carries on a line of its own. The mutation is
`tools/loop/tests/loop-mutations.sh` 883.2, the guard that reads the refusal out of the record rather than the note it
quoted. A hand analysis
reads the same field and must not re-parse a note or a transcript for a figure the record already holds.

The adoption a closure records is the same kind of fact, and it takes three records rather than one because three
sites write it: the key a new record is built with (`tools/loop/state.sh:1105`), the join arm a second account
travels through (`tools/loop/state.sh:1135`) and the flag the one writer both adoption paths go through passes
(`tools/loop/leftovers.sh:66`). The case is `state#anAdoptedClosureIsRecordedAsOne`, which reads all three, and the
mutations are `tools/loop/tests/loop-mutations.sh` 1064.1, 1064.2 and 1064.3 in the order the sites answer it — each
must move that case red for its own reason: the fact absent, the join dropping it, the writer passing no flag.
Measured 2026-11-25 (issue #1068): the set carried no entry naming the case over 2 160 lines, so each of the three
sites was revertible with its case green, and the red the case had when it was added — `unknown argument --adopted`,
2026-11-24T19:06:27Z — decides nothing about a later drop of the field.
The merge lands in the project's **own** tree, and what a merge there moves is the branch that tree holds — so
the landing step reads the checkout instead of assuming it, and refuses a tree switched off the base branch
while the run is open, naming both branches (the start's own guard covers only the tree a run is *opened* on,
#301). Without it a checkout that merely fast-forwards absorbs the merge: the item's commits land on a third
branch, `main` does not move, the run re-reads the unchanged base and closes the item with `status/fixed-by` on
a fix the base never had (issue #308, from #301's review, 2026-10-24). For the same reason the base the run
records is only ever a commit the base *branch* carries: `set-base` asks the branch and refuses anything else,
so a closure cannot be recorded against a tree the base does not have. The closure's own write reads that claim
(issue #715): — `close.sh --landed`, handed the `merged.sha` the
run recorded — and is refused with `not-on-base` unless the base branch carries it, and the loop asks the same
question *before* it writes `status/fixed-by`, because a refusal that arrives at the closure leaves the item
settled on a fix the tree does not have and the pre-screen never revisits a settled item. A closure that names no
commit asserts no landing (a person's not-planned retirement, a check's metric closure) and is untouched.
The same pre-flight compares the **base branch with its remote-tracking base branch** before the pre-screen is paid
for: a base branch that carries a commit `origin/<base branch>` does not have is refused at exit 5, before any
item and before any adoption, with the unpublished commits and `git push origin <base branch>` printed and
recorded in the stop reason `report.sh` prints. Without the reading a base carrying a landing the remote never
received is worked on as though it were current, and any later `git reset`, `git checkout -B` or tidy-up drops
the landing while the tracker still says the work landed (issue #1463). The check reads the remote-tracking ref
only when it exists, so a project with no such ref is not refused for a comparison it cannot take. The run never
creates the state it refuses (#1788): an adoption of a branch the base cannot fast-forward is refused before anything
is written rather than replayed onto the base, and a base already ahead of its remote is named in the report as a land
action — `land <base> onto origin/<base>` with the publish command — so a caller can repair it
(`land#aReplayThatWouldAdvanceTheBaseIsRefused`, `run#theBaseAheadOfItsRemoteIsRefused`).
The base's own CI is read at the same start when `LOOP_BASE_CI_CMD` names a command (`tools/loop/run.sh:1036-1049`):
`success` and `passing` are the green base, `failure`, `timed_out` and `startup_failure` refuse at exit 3 with
`base-ci-red`, and `''`, `skipped` and `cancelled` are noted as a reading not applied — a superseded pipeline holds no
opinion on the base, so it is not a red base (#1813, `run#aCancelledBaseRunIsNotARedBase`).
A red base names its cause when the profile names a second command, `LOOP_BASE_CI_CAUSE_CMD` (`tools/loop/run.sh`): the
reading is one word, so the engine runs that command on the refusal branch only and records its first line in the
`base-ci-red` event and in the stop reason — which is what tells a red base that is one flaky test from one that is a
build failure (#1934, `run#aRedBaseNamesTheCauseItRead`).
The same pre-flight reads that tree's **uncommitted work**, because every merge the landing step makes lands there
and refuses dirt: a run whose project tree carries a modified, staged or untracked path git does not ignore is
refused at exit 5 before the pre-screen, before any item and before any adoption, with the paths printed and
recorded in the stop reason `report.sh` prints. It is a refusal and not a cleanup: the kept worktree's
dirt has `--reset-worktree` because the run wrote it, while this tree's dirt may be its owner's edit made while no
run was live, and nothing the run can read tells the two apart, so the refusal discards nothing. Measured over this
loop's archive (#798): four items were recorded `unmergeable` for a tree the landing step refused only after their
budget and their gate (#668, #675, #769, #782), the last of them for two files that cost one run and two items.
The same pre-flight refuses a project tree whose **index disagrees with HEAD** before the pre-screen under
`refuse-tree-with-staged-changes`, printing the count of staged paths and at most the first three of them: the run
stages only inside its worktrees, so a staged difference at the start is never its own, and a staged deletion left
the tree without its `tools/loop/run.sh` once (issue #1815).
No item is replayed onto a tree nobody reviewed: a branch that is not the run's own work is `adopt-item`'s
decision, taken on what a stranger to the run can check. A review round is part of that record, in both
directions: the run commits the round onto the branch before its reviewer starts and commits the answer when
it arrives, so a round whose reviewer was killed mid-answer reads as unanswered instead of as a pass. Measured
2026-10-22: the round-2 reviewer of #249 was killed, its report was 0 bytes, and the run that started 15
minutes later adopted the branch, merged it into `main` and closed the item — no reviewer had graded the change
(#262). A branch whose last round answered `PASS` is adoptable; one whose round was announced and never
answered, and one the reviewer refused, is the owner's, and one that carries no round at all was never asked to
a review (`--review off`) and stays adoptable.

The adoption the run takes by itself (`adopt_finished_exclusions`) has a result of its own, and its two refusals are
not the same fact. A branch whose own evidence does not admit it — no archived change of its own, no green
verification record, a reviewer's refusal, a round announced and never answered — is the owner's, and the
pre-screen records it as the decision the run escalates. A green verification record is a measurement that ran and
passed, in one of the two shapes the gate leaves: a JUnit testsuite with at least one test and no failure, or a shell
suite's own console log — a suite's worth of `PASS <group>#<case>` verdicts and no `FAIL` line, which is what
`tools/loop/tests/loop-selftest.sh` prints and what the gate derives its tally from. One case's own log is not the
change's gate: it is the other half of a red proof, the case a blocked attempt's focused run happened to pass beside the
gate that refused the change, and reading it as the verification adopted a branch whose own gate read `failures=1`
(issue #1036, measured on #1006's branch, whose three one-case logs were accepted while its red gate and its
red-on-HEAD proof sat beside them). What the adoption names as the evidence it checked is the set of records it
accepted, never the evidence directory's file list, so a red proof beside a green one is not named as verification. The
cases are `worktree#aSingleCasesLogIsNotTheChangesGate` and `worktree#aShellSuiteLogIsAVerificationRecord`. The green
record's origin is the run's own landing step, not the
worker's diligence: the gate writes its tally and its log under the build output `LOOP_GATE_TALLY_DIR` names, which
is not the change and which the next item's start clears, so `end-item` copies them into the archived change's
`evidence/` unless that change already answers for its own gate — and a gate that did not pass travels as its verdict
and nothing else: `evidence/gate-red.log`, holding the tally's `LOOP-GATE:` and `LOOP-GATE-STEP:` lines, copied whether
or not the change answers for a gate already. That verdict is the run's own statement that its item is blocked, and the
next run reads it before it reads the verification the blocked attempt's focused runs left — `branch-state` answers
`gate-red` and `adopt-item` refuses the branch there, instead of adopting an item its own run had refused. The cases are
`worktree#theGatesTallyTravelsWithTheChangeItMeasured` and
`worktree#aBranchWhoseRunEndedBlockedIsNotAdoptable`. A branch that **is** admissible and still cannot be
merged is the tree's or the base's refusal: the project tree is not clean, it is on another branch, the base
moved — each of them a state a later run finds whole, so the item is work. A branch the base cannot fast-forward is
never replayed onto the base, because a replay would advance the base past `origin/<base>` — the state the pre-flight
refuses — so the adoption refuses it before anything is written, the run sets the branch aside under a
`loop/leftover/` name the next pre-screen no longer finds under the item's `fix/issue-` name, and records the refusal
and the leftover beside the exclusion, so the divergence costs one attempt instead of one per start (#1788). A commit
the run made when a bound ended a child carries a `Loop-Interrupted:` trailer and is refused by the adoption too: it
is a record of the tree, not an answer (`land#aWipCommitIsNeverAdopted`). The run records that refusal as the item's
mechanism `unmergeable` beside the pre-screen's exclusion
(`state.sh adoption-refused`, which keeps the verdict, the reason and the branch as the evidence and refuses to
write a second mechanism onto an item the run has already recorded), escalates nothing and spends no decision
slot, and the report prints it: `excluded: #21 needs-decision (unmergeable)`. The guard is
`land#aReplayRefusalSetsTheBranchAside`. Measured 2026-11-06 on #760: the
pre-screen excluded an item whose branch `branch-state` read `adoptable` the whole time, the adoption had failed
on a project tree that was not clean, and the run escalated it after its owner had answered the only question
it had — one of that run's ten decision slots.

**A rebase invalidates the gate evidence it rewrites** (issue #1482, decision 2 of #1459). A branch's gate evidence is a
measurement of the commits the gate read; `rebase-onto` rewrites those commits, so it writes
`evidence/gate-evidence-stale.md` beside the archived change's evidence on the branch, naming the evidence files it
invalidated, as a commit on the branch. `branch-state` and `adopt-item` read no verdict from evidence that carries that
record — the branch reads `archived-not-green` and the landing refuses it — because CI on the new head is the validation
the repair owes. The cases are `run#aRebaseMarksTheGateEvidenceStale` and
`worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished`.

The owner's answer outranks that record, and the pre-screen is what executes it (issue #847). `answer.sh
--continue` takes `agent/needs-decision` and the hold off, and before this the branch rule read the refused branch
again, wrote both back and posted a fresh escalation comment: an item whose branch carried a finished attempt and a
refused review could not be answered at all. Measured 2026-11-10: #830's answer went on at 05:40:15Z and was
re-escalated at 08:20:31Z with the same sentence, its owner landed the branch by hand, and #845, #832 and #837 sat
under the identical reason — four items of that run's 25 exclusions. The rule is the one a blocked attempt's branch
already had (#232): the attempt's commits are kept under a leftover name, the item's branch is cut fresh from the
base, and the item is worked. What binds an answer to an attempt is the question the answer quotes
(`<!-- answers: … -->`, #196), so the branch rule's question names the attempt it is about — the branch and the head
commit it carries — and an answer to an earlier attempt's question leaves the current one standing. A rename git
refuses, because another worktree stands on that branch, is named on the item and the question stays: a set-aside
that did not happen must not read as one that did.

A number a change carries is the output of a command in its record, or it is not a claim. The worker's package
hands it the block that reads the change's own numbers — the paths, the checks the pathspec owes, the tallies the
tree carries, the suite's declared case count with the command that printed it, the gate's own timing, and the
delta's scenarios against the cases that name them (`tools/loop/measure.sh`, named by `LOOP_MEASURE_CMD`) — and a
number it takes outside that block travels with the command that took it. Both task texts say so: the worker's
that a number with neither is left out, the reviewer's that a number no command produced is a `NOTE:` (a
correction — deleting or fixing it needs no new claim, case or assertion) and only a number the change's own
contract depends on is `BLOCKING:`. Measured 2026-10-21 (issue #244): 11 `VERDICT: PASS` against 29 `FAIL` in the
round-1 reports, with 147 `UNPROVEN` claims, most of them a count or a timing nobody measured — and a second round
is another whole agent pass, 90 to 99 % of an item's wall clock being model latency.

A branch the run made is a leftover once its work is in the base, and it goes when it goes: the run removes the
branch it committed for an item and merged, releasing the kept worktree from it first (git refuses to delete a
branch a worktree holds) and deleting it with git's own safe delete, which refuses a branch whose work is not
in the base. The run's **end** sweeps the rest — every branch the loop names whose patches the base already
holds — by asking all **four** readings: **patch identity** (`git cherry`), ancestry, identical content of the
files the branch touched, and the branch's archived change on the base. Patch identity is the one the loop needs,
because it lands work as `fix: … (#N)`, so a landed branch is not an ancestor of the base; the four together are
what the item's measurement used, and they keep a branch that merely looks landed from being deleted. The sweep
refuses a branch a
worktree holds, a branch that still carries unlanded work, and a branch whose change's **last** round answered
`review-failed-round-*.md` — a refusal a later round repaired is not the branch's verdict, so a landed branch that
refused once and passed after it is swept like any other landed one (#975). It prints what it removed and why it kept the
rest, and without `--apply` it removes nothing at all. The manual command that answers "what has the loop left behind" (`tools/loop/loop-clean.sh`) removes the
same landed branches together with the scratch paths. Measured 2026-10-27 on the tree that carried #239: 28
branches were leftovers, 12 of them `loop-*` run branches, and the run's end removed none of them.

The candidate set is the **names the loop makes**, and one of those names is a thing set aside rather than a thing
in flight: `start-item` renames a blocked attempt's branch — an attempt whose rework the run's own bound ended
included (§7e) — to `loop/leftover/issue-<n>-<slug>-<utc>` so the attempt's commits stay reachable while the item is
worked again. That namespace was in no pattern either path enumerated
(`loop_own_branches`, `git branch --list 'fix/issue-*' 'loop-*'`), so a set-aside branch was not *kept* by the rule
that protects unreviewed work — it was invisible to it, and one whose work had landed by hand stayed for ever.
Measured 2026-11-06 (issue #803): eight set-aside branches on this tree, one to three commits each, and neither
`prune-landed` nor `loop-clean.sh` named one of them. It is a candidate now, judged by the same four readings as
every other branch: patch identity removes a set-aside branch whose work the base carries, and a branch whose
patches the base does not have is kept and named as work the base does not have. No disposition record is read
beside it — the branch's own name carries the issue, the slug and the UTC it was set aside, and what was missing was
a reader of that name. The remote arm's two patterns stay two: a blocked attempt's branch is renamed locally and
never published.

The sweep has **two arms**, and both read the base the remote publishes. A branch the loop published is in no local
namespace: the run merges the work on the base and drops the branch it committed, while the push that published it
never deletes a remote ref, so `git branch --list` cannot see it and every sweep missed it. Measured 2026-11-03:
`gh api repos/Framstag/NaviVeylin/branches` listed 16 `fix/*` heads beside `main`, and `git merge-base --is-ancestor
origin/<b> origin/main` held for 10 of them — and the loop's own adoption, a `merge:` commit on the base, left
`origin/fix/issue-728-…` standing (#763). The remote arm's candidates are the names the local arm owns, resolved on
the remote — the two patterns are fetched (with `--prune`) before they are read, so the tips judged are the published
ones and not this clone's cache of the last fetch: read from the cache, a head somebody advanced meanwhile was judged
landed at its stale tip and deleted with the commits it had gained since, unattended, on a shared remote. So a ref
the loop never made is never a candidate, and a head the base does not carry stays whatever this clone last fetched;
its base is the fetched `origin/<base branch>`,
because `run.base` is the pin the run started on and a branch that landed while the run was open is unlanded against
it — that reading kept a fully landed branch with `carries work the base does not have` (#727, #763). Before it
deletes anything on a shared remote it takes the one reading nobody else can make: `gh pr list` says which heads are
open pull requests, and a branch that is somebody's review stays. That read is retried within the recorded
`LOOP_RETRY_OPEN_PRS_MAX` / `LOOP_RETRY_OPEN_PRS_DELAYS` bound, so one failed answer does not keep every remote ref
before the next start; when the read still fails, every remote ref is kept and the summary names the count it kept
(issue #1516). A forge that cannot be read keeps **every** remote
ref: an outage is not a forge with no pull requests. This is the loop's first unattended destructive write to a
shared remote, so the delete is the remote's own `git push origin --delete`, which a protected branch refuses, and it
carries a `--force-with-lease` for the tip the ref was judged at — a ref that moved between the read and the delete
is kept, not removed with whatever it gained.

### The guard census (issue #893)

A guard is history: the issue number in its comment is the run that failed once, and the refusal text is the rule
that keeps it from failing that way again. `tools/loop/census.sh` reads that history without writing anything. It
prints the guards whose cited item is **closed**, the guards whose refusal phrase appears in **no case body**, and
the guards citing **no issue at all**, plus the one total a retirement uses: a guard whose patron is closed **and**
whose refusal no case carries. `--json` carries the lists behind the counts. A count the tracker could not answer
is printed as `unread` with the reason, never as zero; the two offline counts are still printed.

The census refuses nothing, changes no label and is read by no run. A retired guard needs the census's closed patron
*and* no case carrying its refusal, and a person's read of the diff; a guard whose case carries its phrase stays even
when its patron is closed, because the rule still has a test. Run it before a cleanup, not on a schedule:

```
tools/loop/census.sh
```

The 10 % threshold and the retirement record belong to the change that does the retiring, never to `loop.conf`; a
profile that could tune the threshold could make a healthy engine look like a cleanup. Measured 2026-11-16 on this
tree (`tools/loop/census.sh`, before the census was committed in this change): `guards: 94`, `closed-patron: 4`,
`no-case: 72`, `no-patron: 90`, `unheld: 2` — 2 of 94 is 2.1 %, below the change's 10 % stop rule.


The pre-screen at the **item boundary** is a reading, not an answer, when it fails: `pre_screen_boundary`
(`tools/loop/prescreen-arm.sh`) keeps the status the start's `pre_screen_verdict` does not see at a boundary, records
a nonzero reading other than the nothing-eligible stop through `state.sh prescreen-failed <status>`
(`.run.prescreen.failed` and `.run.prescreen.status`, never replacing `.queue`) and ends the run with a reason naming
the pre-screen at the item boundary and its exit status (issue #1472). Measured on the base of that item:
`tools/loop/run.sh:1038` discarded the status with `|| true`, so an outage the pre-screen refused with exit 2 read
as an empty queue and ended the run politely on `queue empty`. The guard is
`run#aBoundaryWithoutAReadingKeepsItsQueue`; its mutation is `tools/loop/tests/loop-mutations.sh` 1472.1.

A live change that lost its files is refused before any item is selected (issue #1530): a directory under the
change family (`LOOP_CHANGE_SOURCE_DIR`) other than `archive` that carries its `.openspec.yaml` and no other
file is named `change-empty=<family>/<name>` on the pre-screen's stderr, and `pre_screen`
(`tools/loop/prescreen-arm.sh`) returns `LOOP_REFUSE` (5) so the run records the arm's exit status and starts
no agent. A live change still holding another file passes the walk unchanged. The guard is
`run#aChangeEmptiedUnderTheRunIsNamed`; its mutation is `tools/loop/tests/loop-mutations.sh` 1530.1.

**An item whose change request is waiting on its required check is a record, not a second attempt** (issue #1485).
When the forge answers that a required check is still running, the close arm records `landed: request-open` with the
request's number and the check (`state.sh done --landing-state request-open --landing-request <n> --landing-check
<name>`), leaves the item's in-progress mark and its branch in place — the closure is `skipped`, not `closed` — and
the next pre-screen reads that record from the run's state and offers the request with the verdict `request-open`
instead of queueing the item for a child again, the request number travelling into the exclusion. The guard is
`land#aRequestOpenItemIsNotWorkedAgain`; its mutation is `tools/loop/tests/loop-mutations.sh` 1485.1.

A request recorded open is answered again rather than left for a person (issue #1507): at each boundary and at the
run's end the arm asks the forge again for every item whose record carries `landed: request-open`, records
`pr-merged` (closing the item, releasing its branch and naming the merge commit) or `forge-merge-refused` with the
reason, and counts a still-pending pass; after `LOOP_REQUEST_OPEN_MAX_PASSES` passes it is not asked again and the
report names it with its request number. The guard is `land#aRequestRecordedOpenIsAskedAgain`; its mutation is
`tools/loop/tests/loop-mutations.sh` 1507.1.

The boundary a pre-screen pass offers an item at is recorded with the reading itself (issue #1488):
`state.sh queue --boundary-id <id> --read-at <iso>` writes `.run.prescreen = {id, at}` beside `.queue` (the
fallback id and moment come from the write when a caller names neither), and `prescreen.sh` supplies its own pass
identifier and the moment it started reading. `state.sh start` copies that boundary onto `.current.boundary` and
the item's `.live[]` entry, and `state.sh show` prints it as ` · offered by reading <id> at <at>` beside the
current item, so a later pre-screen pass that replaces the queue does not change which reading the item in flight
names. The guard is `run#theStartNamesTheBoundaryThatOfferedIt`; its mutation is
`tools/loop/tests/loop-mutations.sh` 1488.1.

The boundary offers a conflicting standing request to the rebase before the ceiling is read (issue #1497, folded from
#1483). `rebase_conflicting_requests` (`tools/loop/leftovers.sh`) lists the owner's open requests and offers each
request the forge answers `CONFLICTING` to `rebase_onto_base`; `run.sh` calls it before `poll.sh` and `loop_state
tick`, and `prescreen.sh` calls it under the write guard before its branch-state read, so a branch the base moved
under is repaired rather than parked as the owner's question. The pass is idempotent per boundary (a branch that
already carries the base is skipped) and a dry run skips it and writes nothing. The guard is
`run#aConflictingStandingRequestIsRebasedAtTheBoundary` with `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked`;
its mutation is `tools/loop/tests/loop-mutations.sh` 1497.1.

The boundary hands every standing request of the owner's own that the forge does not answer `CONFLICTING` to the close
arm's landing (issue #1491). `land_clean_requests` (`tools/loop/close-arm.sh`) reads each open request's `mergeable`
and hands it to `land_clean_request` unless the forge answers `CONFLICTING` — that class belongs to
`rebase_conflicting_requests` above — so a request the forge has not computed yet (`mergeable` `UNKNOWN`) reaches the
arm's own mergeability wait (`forge_merge_ready`, `LOOP_PR_MERGE_WAIT_SECONDS`) instead of sitting out the run. The arm
decides the rest: the landing, the pending-check wait and the closure stay its own. The guard is
`leftovers#aCleanRequestIsLanded`; its mutation is `tools/loop/tests/loop-mutations.sh` 1491.1.

A request that the base moved under reads `CONFLICTING` at the item boundary, and nothing wrote it down there
before `boundary_record_conflicted_requests` (issue #1493): `close-arm.sh` reads the open requests once at the item
boundary, after the pre-screen (and after the rebase offer the sibling child adds), and emits `pr-conflicted` with the
request's number, head, base and `mergeable` reading for each one that still reads `CONFLICTING`; a mergeable request
is left alone. `run.sh` calls it after `pre_screen_boundary` so the next reading and a person both see which request
is stuck. Measured on the base of that item: only the close arm's own ask named a conflict
(`tools/loop/close-arm.sh:171`, `forge-merge-refused`), so a standing conflicting request stayed absent from the
run's record. The guard is `run#aConflictedRequestAtTheBoundaryIsRecorded`; its mutation is
`tools/loop/tests/loop-mutations.sh` 1493.1.

The boundary closes an item whose request the forge merged outside the run (issue #1551). `land_clean_requests`
(`tools/loop/close-arm.sh`) reads the owner's merged requests beside the open CLEAN ones, and for a request whose
branch names an item that is still open and whose merge commit is an ancestor of the base (fetched and
fast-forwarded before the closure) it closes the item through the same closure path with the merge commit as
`--landed` and as its evidence; a request merely open, another author's, a branch naming no item or a merge
commit the base does not carry closes nothing. The guard is `land#aMergedRequestClosesItsItem`; its mutations are
`tools/loop/tests/loop-mutations.sh` 1551.1 and 1551.2.

## §7e Leftovers, the report and the queue

A publish the remote refused is a **leftover**, and the report names it. `push_branch` is the loop's only push and it
returns a status now: a refusal is read at the call site, written by `state.sh publish-refused` beside the landing's
sha — the branch, the local head the push tried to publish and what the remote's tracking ref names instead — and
printed in the report's branches block as `publish refused: <n> — <branch> (local <sha>, remote <sha|nothing>)`. An
item's refusal is hung on the item, the base's on the run, and a branch refused twice is one entry. The rule exists
because the refusal used to be one stderr line and a dropped event: two runs closed normally on heads no remote
carried (`! [rejected] fix/issue-1006-… (non-fast-forward)`, issue #1027), so a reader comparing a closure's sha with
the remote had no sentence that explained the difference.

The report's landings figure compares each landing's recorded `merged.sha` with the base's remote-tracking branch
(`refs/remotes/origin/<base>`) before it counts it: a commit `origin/<base>` does not carry is not counted as a
landing and is named on the `landings:` line as unpublished, with its item, branch and commit, because the count is
the one line a person reads to decide whether the base is trustworthy (issue #1464). The comparison reads the
remote-tracking ref only when it exists, leaves a closure whose record carries no `merged.sha` as a record with no
commit — no unpublished figure and no failure — and never fails the report. The cases are
`land#anUnpublishedLandingIsNamed` and `land#aPublishedLandingIsCounted`; the mutations are
`tools/loop/tests/loop-mutations.sh` 1464.1 and 1464.2.

The report reads the scratch root its own invocation resolves **and** the root the kept worktree resolves, because a
suite creates its trees under the root of the tree it runs in and the gate runs the suite inside the worktree. When
`--worktree` names this tree the two are one directory spelled two ways, so it is scanned once — compared as written
they never match, and the report would list each tree twice and count its bytes twice. The same age rule and the same
process evidence apply to both, so a tree a live suite is writing into stays kept wherever it stands. Measured
2026-10-23: 305 MB in four `loop-selftest.*` trees and four `run.sh` poll loops under `.pi/worktrees/loop/.pi/tmp`,
three of the trees past the threshold and three of the runs past their budget, and the report printed its heading with
no entry at all.

The root is not the whole of it: a suite's trees and the mutation harness's are two **names**, `loop-selftest.*` and
`loop-mutations.*`, and a report that globbed one name left the other for ever (issue #1158). Measured 2026-12-02:
`.pi/tmp/loop-mutations.Wus9RQ`, 34 MB of engine backups nine days old, named by no report while thirteen
`loop-selftest.*` trees beside it were. Both names are swept with the same age rule and the same process evidence. The
mutation tree is the one tree of the loop's whose files are **not** the engine: they are the mutations a killed pass
had planted, so the report names the tree as the harness's own and `--apply` removes it whole, and nothing ever reads
a file of it back.

The report also answers for the **trees** the loop made and stopped keeping. The run keeps one worktree —
`LOOP_WORKTREE`, `$LOOP_ROOT/.pi/worktrees/loop` — and the trees of the runs that kept one per item are named by
nothing: not the configuration, not a state field, not a branch marker, so no arm reported them. Measured 2026-11-06
(issue #803): `.pi/worktrees/` held ten directories, the run's own and nine beside it, four of them still registered
with git. The arm walks the worktrees git knows, under that directory only, skips the one the run keeps and the one
the invocation was pointed at, and judges each of the rest by what it holds — the reading a branch gets one level
down: uncommitted changes, or a HEAD the base does not carry, keep the tree and are named as the reason it is kept,
and anything else is named with its size and removed with `git worktree remove --force` only under `--apply`. It
runs after the branch arm, so a landed branch that a tree nobody keeps holds is judged as checked out first and the
tree is released afterwards: the next run finds the branch landed and removes it, rather than this one deleting a
branch a live tree stands on. A directory under `.pi/worktrees/` that git does not know as a worktree is not read at
all — removing it would need the refusals `loop_scratch_remove` owns for the build paths, and that is a second rule
for a second case.

The report also answers for the **item directories**, the largest thing the loop keeps and the one no arm named: one
directory per item holding that item's event stream, its package, its reports and its leftover patch. Measured
2026-11-06 (issue #802): `.pi/issue-loop/` held 3.6 GB over 264 item directories, one event file 63 MB, and
`loop-clean`'s arms were the kept worktree's build paths, the scratch trees, the branches, the worktrees and the
change sources — none of them this. They are also the loop's evidence, so a directory is released only when two
readings agree: nothing inside it has been written for `LOOP_ITEM_ARCHIVE_DAYS` (14 days here, which released 105
directories and 1 411 MiB on the day it was measured and nothing younger), **and** the run's own state records the
item `done` with `metrics.closed: yes` — the offline reading of "the tracker closed it". No record, another result,
or a landing the run was not allowed to close is an issue still open and still citing its directory, so it is kept and
named with that reason. `--apply` removes exactly what the report named, a state file that cannot be read keeps every
directory, and a `0` retention is the switch that releases none.

What it does with an answer that arrived cut: the report a review round is decided from is the file the child's
answer reached, and what reaches that file can be short. On 2026-10-20 an item's round-2 report stopped
mid-word — `… and the post-restore gre`, 6 067 bytes, ending on the newline the adapter adds — while its own
text recorded all seven delta scenarios as PASS and round 1's blocking finding as closed; it carried no
`VERDICT:` line and no `LOOP-BLOCKING:` line, so the run read the missing count as a refusal, took another
worker round, recorded the item `blocked` and escalated it, and a person had to read the report to learn that
nothing was wrong with the work (#224). The **shape** of the answer decides it, never its content: the adapter
prints exactly one newline after every answer it hands the run, and the prompt asks for a `VERDICT: PASS|FAIL`
line in the report's closing block, so a report that carries no `VERDICT:` line — or one whose last byte is not
the adapter's newline — is an **incomplete child answer**. The missing line is what caught the measured
incident; the missing newline covers a report that was never handed over whole. The line is read where it stands,
fence or no fence: a reviewer that writes its closing block as inline code — `` `LOOP-BLOCKING: 3` `` then
`` `VERDICT: FAIL` `` — wrote the line its prompt asked for, so one backtick at each end is taken off before the
answer is judged, and both the completeness reading and the count are the ones inside the fence (#793; measured
2026-11-06, both of item #788's pre-gate reports ended that way and a complete refusal was escalated as no
reviewer having refused the change). The run says so, asks the same
round once more (same prompt and same diff, the answer kept beside the cut attempt as
`reviewer-report-<n>-retry.md`) and decides on the answer that arrived. A
round the run itself ended already says so in its report (`LOOP-TIMEOUT`) and is not retried; two cut answers
in one round **after** the gate block the item with *the reviewer's report was cut short twice*, and the branch
carries no review-failure marker, because no reviewer refused that change. The round **before** the gate is not
that case: it refuses nothing by its own contract, so its second cut is recorded `unanswered` and the gate child
supplies the item's verdict (issue #953). A round the run's own **bound** ended is neither: the round is restarted
once in the same run, in a fresh session on the input the cap bounded and with the findings it had written, and
only a second bound is the cut above (§7b, issue #918).

What a bound cut is, and what it is not: a round the run's own bound ended — the run's deadline, or the role's
turn bound — carries `LOOP-TIMEOUT`/`LOOP-DEADLINE` and no `VERDICT:`, and reading that as a refusal named a
reviewer that refused nothing and bought a rework worker for it (#247). The round being *cut* was recorded, but the
**item** was recorded `blocked` and escalated, which is a different fact and was wrong: measured 2026-11-05 on
#780 — its tail wrote `LOOP-VERDICT: closed`, its gate read `tests=460 failures=0`, `evidence-check.sh` passed, its
change was archived and its branch held three commits — and review round 1 was ended at the turn bound after 53
turns, after which the item was recorded `blocked`, given `agent/needs-decision` and `status/on-hold`, and counted
towards the run's two-blocked stop; #783, #767 and #763 reached the same state the same day. An item the loop's own
bound cut is therefore recorded **`cut`**, the fifth result beside `done`, `skipped`, `blocked` and `falsified`:
it carries `bound` and the key the bound is recorded in — a round the run ended as much as the item's own child
(the run's items #898 and #883: a reviewer turn bound at 110 turns and an item's context bound inside the reviewer phase are
the two records this answers) — it writes no decision label, it is named on a line of its own (`cut short by the
run's own bound: …`) instead of in the blocks, it does not enter the two-blocked streak `state.sh next` stops on, and
the run takes no second pass over the queue after it, because that pass would re-exclude the item whose branch the
cut child had just made (#674's rule, one result wider). The same holds one level down, for the **item's own child** (issue #790): a worker, a gate
child, a tail or the rework worker of a refusing round the run ended at its role's turns, at the child clock or at
the run's deadline leaves a phase, not a finding — #788, #778 and #759 each sat in one run's state as `blocked`
with a bound's reason and a 4–6 k-line patch beside them, so the next reader had to read the mechanism to know the
item was work. What the branch carries is that phase, recorded where a later run reads it: a round the **reviewer's
child** never answered is `review-round-<n>-cut.md`, with the announcement of the same round withdrawn in that
commit, so `branch-state` reads `adoptable` rather than `review-unanswered`; a refusal whose **rework** the bound
ended keeps both the announcement and the refusal — the refusal is written when the round answers, and not only when
the run ends on it (#975) — and puts `review-round-<n>-rework-cut.md` beside them (issue
#788), so `branch-state` reads `rework-cut` — a phase its next attempt resumes, never a question — and the next
pre-screen offers the item as work with its branch named, `start-item` setting that branch aside. Both readings
are the same rule: nothing the loop ended itself may arrive at the pre-screen as an item its owner owes an answer
to, because that answer is a slot of the decision ceiling spent on a question the loop asked itself.

The item's **own** worker is the one cut that is not that phase (issue #1039). #1021 was ended at the worker role's
recorded turn bound of 200 turns on three consecutive runs and #984 on two, each `result: cut`, `stopReason: bound`,
`boundKey: LOOP_CHILD_TURNS_MAX_WORKER`, `boundValue: 200`, `merged.sha: null`, 248 and 234 leftover files, 0 commits,
about 10 min and 0.48 USD — nothing merged, so the tree was still the base and there was nothing to resume: the next
run started from the base and paid the same 200 turns. That cut says nothing about a phase in flight; it says the item
does not fit one child, which is the finding the context ceiling already writes as the shaping verdict `too-wide` —
`status/on-hold` and `agent/needs-shaping` in the one write `labels.sh` makes, its comment opening `too-wide: the item
wants splitting into children` and naming the bound and the figure it reached — so the item leaves the queue for a
person to split instead of arriving at the next pre-screen as work. Every other bound keeps the phase reading: the
child clock, the run's deadline, a review round's turn bound, the gate child's, the tail's and the rework worker of a
refusing round all leave work the next run resumes at the size it was. A round the
*transport* cut twice is not this: no bound ended it, so it stays a block with its reason, because nothing about it
says the item is converging. A round a bound ended is the item's class as well (the run's item #898): its record carries
`bound` and the key the round reached, `state.sh` prints that pair in the report's `stop` cell as it does for a
bound-ended child, and the round's own number, key and figure stay in `metrics.roundBound` beside it.

A hold the loop itself wrote is the loop's own ask, so it is not silent: the report names it on a line of its own,
`reshape requests: #<n> · #<n>` (or `none`), immediately after the one naming the decisions, and the two lines are
disjoint (#1067). Measured 2026-11-24: a round ended #1064 and #1021 at the context checkpoint — 91 140 and 90 092
tokens — wrote `status/on-hold` with `agent/needs-shaping` for both and merged neither, while its owner-facing line
read `decisions the owner owes: #908 · #905 · #903`, because that line is built from the decision label a hold by
design never writes. The new line is a request and not a question: it names the run's own items a shaping verdict held
with no decision label, plus the pre-screen exclusions recorded `held` whose evidence names the profile's shaping agent
— the same item met by a later run, which is why `prescreen.sh` writes that label into the held item's evidence, the
report reading the state and never the tracker. It writes no label, moves no verdict and no count, and a hold carrying
no shaping label — a person's own park — stays off it. Its title is English prose and names no profile value, so no
engine spells the vocabulary.

A **block** the run's own bound caused was the same fact one result over (issue #786), and is now that fact: the
item's tree was left mid-phase, its work is kept exactly as the child left it and its patch is named in the
record — but its result is `cut`, like every other phase the run's own bound ended (issue #790), and the mechanism
`bound` rides beside it as one class of the vocabulary, beside `refused`, `unmergeable` and the eight classes the
run's other arms record (issue #865). That one word is
what a state's own table and a mechanism's spend are read from, and it is never the word a reader needs to tell
work from a refusal: no decision label is written (so the cut spends none of the decision ceiling), the note says
the attempt waits for the next run, and `state.sh next` never reads a cut as a refusal, because a refusal predicts
the next item's failure — the same gate, the same provider, the same tree — and a bound predicts nothing about an
item that starts a fresh worker on a fresh tree. A state a run wrote before issue #790 carries the same fact as
`blocked` with `stopReason: bound`, and `next` still keeps that pair out of the streak, so a run that resumes an
older state reads it as it always did. Measured 2026-11-05: five of six runs stopped on the two-block streak with
758 of 3 211 budgeted minutes used, six of that day's eight blocks were bound cuts, and the first run carrying the
per-role turn bounds ended after 156 of its 480 minutes with three of six items ended at exactly 110 turns.

The **context** bound is the one of these a run resumes itself (issue #851). The run of 2026-11-11T11:37:08Z cut two
of its eight items there — #847 at 200 174 tokens after 142 turns, #839 at 200 869 after 125 — keeping 1 010 460 B
(160 hunks over 5 files) and 1 323 610 B (188 hunks) in their own patches, and the two are 33.08 of the run's 75.45
Mtok (44 %) that closed nothing; the run then stopped `queue empty` at 15:14:07Z against a 23:05:00Z deadline, 435 min
of its own budget unspent, with both patches in hand — and the next attempt applied neither (2 of 2, `run.resumes`
records `outcome: no-apply`), because the base had moved between the runs. So the run applies the patch itself, onto
the branch's own `HEAD`, and starts **one** continuation child from it (`worker-prompt-continuation.md`, step
`worker-continuation`, the role `worker` and its bounds unchanged); the item is then that child's answer as any item
is. Three limits make it safe: one continuation per item, and a continuation a context ceiling ends stops the item on
the shaping verdict `too-wide` rather than as a second `cut` (issue #956: the run of 2026-11-17T10:58Z → 16:25Z
continued five items — #883, #894, #911, #917 and #950 — from a killed run's kept patch, and the four that stayed
blocked (#917, #950, #894, #911) paid 78.7 Mtok of its 120.3 Mtok (65.4 %) and closed none, each stopped at the
recorded 143 124 checkpoint and blocked `refused`, `outside-write` or `child-blocked`; the run printed `cut 0`
and `bound 0 of 14` and no continuation report of it carries a `LOOP-TIMEOUT` line, so no continuation of that run
was ended by a ceiling at all — the shape this limit covers is the one `run#childPastItsContextBoundIsCut`
exercises: a continuation a context ceiling ends, and that ceiling has measured the item's *size*, so the `cut` it
used to record handed the item back to the next run at full size. The reason names that ceiling and the phases that
child listed, and the hold it writes is the shaping inbox's —
`too-wide` is one of the profile's `roles.shapingVerdicts` — never a decision); a patch the applier does not take
leaves the item `cut` with the non-apply recorded
(#754's own answer, and the shape of a child the bound ended before it wrote anything, whose patch carries no hunk),
and no continuation is started once the run's deadline has passed: `run_child` would end it on its first second and
record the **clock** where the context bound fired, which is the distinction #829 and #785 are about. The reading the
bound takes is the child's own lines of the stream, not the whole file: every child of an item appends to one stream,
so a reading taken from line zero is the item's largest context and a fresh session would be cut on its first reading
by the number that ended the child before it (measured in this change's own first red run).

What the round a corrective refusal buys is handed: a refusal whose every finding is subtractive —
`LOOP-CORRECTIONS-ONLY: yes` — at the round budget buys one more round (#187), and that round exists to decide
whether those findings were answered, not to grade the change a second time. So it is handed the correction
round alone, `git diff <the refusing round's HEAD>..HEAD`, with the refusing report quoted in its prompt; a
finding the tree still carries is a `BLOCKING:` finding there, and a correction whose hunk is missing is an
unanswered finding rather than an absence to report against the diff. The range is why the round is affordable
at all: the whole change is the #204 reading surface, measured at 435 KB and 9 935 changed lines (9 364 of them
generated output) for item #126, and two rounds have already graded it. What the narrowed input does *not*
remove is the reviewer process: #245's owner kept the round and narrowed what it reads, so the re-reading is
what this change saves and the 300 to 420 s a round costs still stands.

What it does when it cannot proceed: an item that needs a decision is **escalated** — the work already done
is named on the item, the item is marked as awaiting a decision, and the run takes the next candidate. The
work is preserved rather than abandoned (I11), which is the part the prose-era loop got wrong by treating a
mid-item decision as a failure. A label write the tracker refuses is a fact of the run, not a swallow: the
transition that failed is recorded with the item, so the report names an item whose decision was never written
and an item whose in-progress mark the run could not take off — measured 2026-10-23T11:38Z, a run recorded
item #260 blocked with no decision label while nothing was ever posted on it (issue #279).

The report a run prints at its end is the run's product, and it answers three questions without the caller
opening the tracker (#208): **which** items were handled and how each ended — the per-item table, with the
item's own recorded reason when the result is not a closure, and, when a block stopped on one of the loop's known
mechanisms, which one (`refused`: the last review round refused the change; `unmergeable`: the base would
not take the branch; `bound`: the run ended a child at a bound it enforces; and one class per arm for every other
block, `child-blocked`, `child-failed`, `outside-write`, `reviewer-wrote`, `unanswered`, `uncommitted`, `unverified`
and `contradicted` — issue #865, where `stopReason` was measured null on 108 of the archive's 127 blocked items), so
the spend beside it is totalled by mechanism from the table instead of from the note's
prose (issue #280 — 198.8 M of refusing rounds against 22.9 M of merge refusals over the archive, both recorded
as `blocked`); **what each one cost** — the wall time
`done --wall` records, and beside it the spend read from the child's own event stream: the tools it called with
their count, the tokens it used and what they cost, the largest context it reached, with `-` where nothing was
reported rather than a zero that reads as a measurement (#211) — beside the run-level `spent`, and each item's tokens read against the band
`LOOP_ITEM_TOKENS_WARN` records: the row of an item above it carries how far above it is in a column of its own
and the run-level line names the items above it, which is a **warning and never a stop** (#662), and the row's
column after the band carries the item's tool calls per turn, the shape the spend was made in, read against the floor
`LOOP_ITEM_CALLS_PER_TURN_MIN` records and named for the items below it (#757), and the column appended after that
one carries the reads the item's sessions repeated, `repeat/total`, with the run's rate and its worst item in the
trend (#814), and the column appended after that one names the model the item's worker ran in — the model
that spent the most of its tokens, `+N` for the further models that role spanned, and `-` where the state records
none, so two rows of one run are not compared as one budget (#972); and **what the
caller must now do** — a named action list
whose lines are each read from the state or from git: an owed decision with the question the run wrote (or,
where the state does not hold it, where it is), a branch that carries a patch the base does not have with the
item that owns it, the kept worktree, an item whose gate never completed with its transcript, a label write
the tracker refused with the item it left stale, an item the run's own bound ended (`resume #N`, carrying the
phase it was cut in and the patch its child left: a `cut` is the one result every bound the run enforces leaves,
the run's own deadline included, and the item's note names which bound that was — #788, #850), the kept work
of a record that carries no bound cut (`recover #N`, the shape a tree wrote before `cut` existed — #674), and an
item the **landing itself** refused (`stopReason: unmergeable`) with the branch its refusal names, what that branch
carries by patch identity, the command `git -C <root> merge --ff-only <branch>`, and — where the refusal listed the
tree's dirt path by path — those paths beside the `git -C <root> status --porcelain` that lists them now: a refused
landing is a repair the caller can run, printed once — the branch arm does not name that branch again — while an item
the run escalated keeps the `decide` line it wrote, because that line is the question and not a second landing, and
the run of 2026-11-11T20:36:10Z left #859's whole item payable only by a person who worked the command out by hand
(#863). An item is one line: the two arms are a partition by the result the record states, because the patch is the
consequence of a cut and not its cause, and the guard that read the patch printed #847 and #839 twice in one
run's action list — 2 of its 12 lines — the second time as work the run's clock ended with 7 h 51 m of its budget
left (#850). The class of a block is one function of the step's record: `class_<name>` in `tools/loop/evidence.sh`
takes the record (`step_input_read`'s fields, read through `step_input_field`) and returns the class and the reason
string its site writes, and writes no global — so a class is read and proved one at a time. Those classes have one entry
point, `step_classify <class> <site> [<field>=<value> …]`: it starts the record `null`, fills the fields the site has,
asks the class function for its verdict and hands it to `block`, so no arm builds a block reason of its own and a site
keeps only the facts it records beside the verdict (`review_verdict`, the clock's clause appended to `blocked_reason`, the
`bound` a cut leaves). `tools/loop/block-classes.tsv` is the table of the sites that have moved — one row per class, its
sites and the engine file that calls them — and `block#theClassifierAnswersEverySiteThatBlocks` reads it in both
directions, the way the engine's other tables are read: a site with no row is refused, and a row with no site is refused
(issue #1169; #1315 named the record, #1316 its first class, #1317 the classifier).

The item path a line names is the loop root's and not the state file's directory: the state in place
sits in the loop root, and the state a finished run is reported on is the copy `state.sh init` kept one directory
below it under `runs/`, so `items/` is read beside the state when it is there and one level above it when it is
not — the report of an archived run names `.pi/issue-loop/items/<n>`, a directory the tree holds, and never
`.pi/issue-loop/runs/items/<n>` (#855). A sentence the item's own note already carries is printed once: the note
ends with the patch's own sentence the run wrote there, so the resume line appends it only for a record whose note
lacks it (#855). A count is not
an answer, so `none` is printed only when all eight sources were
read and empty — it never hides a branch that carries work.

Which bound stopped a phase is a recorded figure and not only prose (issue #923). `bound` said the run ended a child
and never what that child had spent, so the archive could be totalled by the class and not by the key: six items a
bound ended, and not one of them with a figure. `run.sh` now reads the child's own `LOOP-TIMEOUT` line back
(`bound_key_value`) and writes the pair beside the class — `boundKey`, `boundValue`, the key naming the value in
`tools/loop/loop.conf` that fired (`LOOP_CHILD_TURNS_MAX_WORKER`, `LOOP_ITEM_CONTEXT_MAX_REVIEWER`,
`LOOP_CHILD_CHECKS_MAX`, the role-qualified key included) — for every phase the run enforces a bound on: the worker,
the gate child, the tail, the rework worker and a review round, before the gate as much as after it. A bound no
configuration records a value for gets neither: the wall clock and the run's own deadline are read as the class they
are and no key is guessed from a neighbour. A review round is not a second kind of ending (the run's item #898): it is the
item's own `cut`, carrying the class and the key, because the bound is the run's whichever phase of the item it
ended. The round stays a fact of its own beside the class — `metrics.roundBound: {round, boundKey, boundValue}`,
because which round it was is what a class cannot carry — `state.sh`
prints it in a `round` column beside `stop`, and `report.sh` counts it on a line of its own — `rounds a bound ended:
N of M item(s) · #issue round KEY=value`. `#898` and `#883` are the records this answers: a reviewer bound ended
each round and each read `cut` with an empty `stop`, which is what a run wrote while the spec kept its class off a
round's ending. The two are never
folded into one: the bound rate is how many items the run threw away, the round line is how many rounds it paid for
and could not read. Both readings are derived on read for a record written before the fields — `lib.sh`'s
`bound_class_jq`, shared by `state.sh` and `report.sh` so there is one predicate and not two — and a round is told
from an item's own cut by the reviewer's role in the key or by its `cut-short`/`deadline` verdict, because the
pre-gate round a record of #857, #791, #875 and #861 names carries the bare `LOOP_ITEM_CONTEXT_MAX` in its note.

The archive's own class is derived the same way, and what the derivation cannot decide is a printed figure rather
than a zero (issue #922). The archive holds 158 states and 511 records, 179 of them `blocked` or `cut` — the only
two a class can belong to, since a closed, skipped or falsified item is recorded with no class by design — and 119
of the 140 blocked and 15 of the 39 cut records name no mechanism at all, because `done --stop-reason` arrived with
#865, after most of the archive was written. The analysis pass totalled the blocked half as
`blocked by stop class: bound 27 · child-blocked 1 · refused 9 · unmergeable 5 · undecidable 98` and, beside it,
`unclassified 119` from `(.stopReason // "unclassified")` — a dash counted as a class, and read as a zero by
everyone who quoted it. `report.sh` totals the population with the same
`stop_class` the state's `stop` column is read through — the 21 of those 119 blocked records whose note still quotes
the `LOOP-TIMEOUT` sentence that ended them reach `bound` — and prints `archive classes: bound 51 · child-blocked 1
· refused 9 · unmergeable 5 — of 179 blocked or cut record(s): 66 decided, 107 undecidable, 6 ended by a review
round, not by the item` (measured 2026-11-15). Three sides and not two: what no evidence decides is `undecidable`
and is summed into neither, because counting it as a class invents one and counting it as decided calls a
measurement nobody made an answer; and a round's ending stays the round's own (#785, #790) even here, read from
`metrics.roundBound` or `bound_round` so a record written before the field counts like any other. A project with no
archive prints `archive classes: -`.

A skip's line names the reason the item records, not the arm that took it. The report prints the item's `note`, and
the skip arm wrote the constant `skipped by the worker` into that note on every skip it took, while the child's own
sentence travelled beside it as `metrics.rootCause` — so the run of 2026-11-11T11:37:08Z printed `#838 too-wide
(skipped by the worker)` and `#844 stale (skipped by the worker)` over two children that had written a paragraph
each, and 441 s and 5.2 Mtok of that run had to be re-opened by hand to answer its two `decide` lines (#854). The
note now carries the reason the child gave, and the constant is only the fallback for a child that gave none, so a
`skipped:` line and the `decide` line built from the same record — which takes the note and falls back to the root
cause — are one sentence.

Every one of those figures is a comparison, and since #815 the bound it is read against travels with it: the state
records the three numbers its children's numbers were measured against — the character bound a tool result is cut at
(`run.toolResultMaxChars`) and the two context bounds an item's largest context is read against
(`run.itemContextWarn`, `run.itemContextMax`), each the value the configuration recorded and `0` when it records none
— `state.sh show` prints them on a `bounds` line and the report names them beside the budget. Both readings depend on
that number: the archive's `LOOP-SPEND-CAP4K` against `LOOP-SPEND-CAP8K` is two bounds' worth of spend, and an item's
`context` column is only readable as "near the stop that ended it" beside the stop. Without it in the record, the
comparison was of whatever `tools/loop/loop.conf` held when somebody read it — and that file is one line a person
edits between runs, which is exactly how the experiment #791 asks for (one run at another cap) is run.

Beside those three, and about the loop rather than about one run, the report says whether the loop is getting
faster and more often right (#247): the review round-1 pass rate, the item wall median, minimum and maximum, the
run's tool calls per turn beside the items below its recorded floor (#757), and — since #814 — the reads the run's
sessions repeated beside the characters the repeat results hold, the characters the repeat rule withheld of them
(#831) as a percentage share of those characters (#866) and the item that repeated most, and — since #759 — where the spend went,
the clock split by phase (model, gate, every other tool), the tokens split by role (worker, reviewer, the round
before the gate, tail) and the share of the tokens spent after an item's first gate, all totalled from the state the
report already reads, each
with `-` and its reason where nobody measured one — and, since #841, which of those figures are a **lower bound**: a
stream a child outgrew is rotated, the rotation's record states the turns and the bytes it took, `state.sh done`
records them as `metrics.streamRotation` (`null`, never zero, for a stream that was never rotated, and no key at all in
a state written before the field existed), and the `truncated:` line prints the run's share of them, the figures
dropped and each item's own — the turns over the items that lost one, the bytes over **every** rotated stream, a
rotation that took only deltas being no lower bound and still what the bound removed — the totals print the same
whether one item was cut or nine, so the extent alone is not
the answer. Measured on the run started 2026-11-09T21:42:41Z: nine of fifteen items, 1 697 turns dropped against the
1 372 the state recorded. It is a **warning, never a stop** — nothing reads the field to end a child — and
`report#aTruncatedStreamSaysSo` is the case, mutation record `268.1` what proves it notices the items go. The
rate is counted from the **verdict** a round ended on (`done --review-verdict`), never from the round count: the
count is the round the loop *attempted* — `run.sh` writes it before the reviewer runs — so a round 1 that refused
and then blocked carries the same `1` as one that passed, and review round 1 of #247 measured exactly that on
`#16` and `#197` (both `blocked`, count 1, `VERDICT: FAIL`). The same count also could not tell a refusal from a
round nobody answered: `#51` carries count 1 as well, and its round 1 was **cut** at the 250-turn bound — its
transcript holds `LOOP-TIMEOUT` and no `VERDICT:` at all — which the run read as a refusal until review round 2.
So the state records the round's verdict (`done --review-verdict`) and four things are told apart and printed: a
round 1 that passed; a round 1 that refused and whose round 2 passed (in the rate's denominator, in no
numerator); a round that ended without a verdict (the answer was cut, the run's clock or its role's turn bound
ended it, it wrote, or the state predates the field — neither a pass nor a refusal, so in no rate); and an item no
round ran for (`reviewRounds` 0, which is `never reviewed` and not a refused round). Beside those four the line says how
much of the run the rate is a rate over: since #936 it names how many of the run's rounds were handed a part the input
cap cut — `LOOP_REVIEW_INPUT_MAX_BYTES` bounds each of the round's three parts, the scale it cut is on the item's
record (`metrics.reviewInput`, #924), and the rate prints the count in parentheses after the passes, so a run whose
rounds read the head of their diff prints `5/5 first rounds passed (6 truncated)` rather than a rate that reads as if
every round saw its whole input. `report#aCutRoundIsCountedBesideTheRate` is the case and mutation record `936.1` what
proves it notices the count go. The third figure the issue asked for,
the landings that reddened `main`, is in neither source the report reads: `state.sh done` keeps a landing's
branch, its commit count and its evidence and no commit, and the `broken-main` sensor identifies its condition by
job and case, so no `gh` read could attribute a red base to the landing that caused it. The report therefore
names the command that answers it (`gh issue list --label broken-main`) instead of reading the tracker from
itself; recording the attribution at landing time is its own item (#709).

What a branch carries is asked by **patch identity**, never by ancestry — `git cherry`, the same question the
item's start and the pre-screen ask. The run lands an item's work as a commit of its own (`fix: … (#N)`), so a
branch whose work was landed, or re-landed, is not an ancestor of the base while its patch is on it: ancestry read
such a branch as unlanded work, refused its item for ever and spent a decision slot on it every run (measured
2026-10-21: one branch at `1` commit ahead and `0` unlanded, issue #228). A branch is a leftover only while it
carries a patch the base does not have, and a landed one is reused by the next start rather than named as work
to land.

An item whose citation nothing accounts for is **reported, not refused** (#281): `tools/issues/resolve-stale.sh`
repairs what the repository's own records state (the full tracked path, a rename, a single surviving
declaration, an archived change's new directory) and reports the rest — the token is named in the run's own
report and the item's state, labels and body are untouched, because a path the tree does not hold may be one
the change itself creates. The pre-screen names the same token in the item's record (`absentCitation`) and
queues the item. Because a park written before #281 is skipped by the next run, it is reversible on request:
`--revisit-parked` reopens an item this tool parked once nothing it cites is absent any more — a body repaired
by hand, a file the tree gained, or a rule that stopped calling a word a citation — and leaves a person's own
hold alone. One reversal is not a reopen: a tombstone keeps its settled state in its own body (the migration's
`Retired` record, whose marker the profile declares as `settledRecordMarker`), the park erased the label that
used to say so, so the reversal restores `retiredStatus` instead of `openStatus` and reports it as `restored` —
otherwise a settled tombstone is read as work, which is what #681 measured on #147: a park, a reversal, and a
worker phase spent concluding `stale`. A citation that stands only in an item's **title** is never rewritten — the resolver writes bodies,
so a bare name there is reported for a person to fix. Two outcomes follow from what the tree holds: a title
naming a file whose tracked path the body already carries leaves the item settled and unwritten (the state every
item repaired from the doubled-directory form ends in), while a title citing a file the tree does not hold is
reported, because the citation is unaccounted for wherever it stands (#226).

What it does when another run is already working: the lock that keeps one run per **slot** is taken **before**
the run writes anything — before the state it would replace, before the pre-screen's queue and before the
adoption path can merge a branch. The slot is the run's whole identity, so slot `n` locks `lock-<n>`, keeps
`run-<n>.json` beside its `runs-<n>/` archive and works in `.pi/worktrees/item-<n>` (#1402): a run waiting on its
gate no longer idles the repository, and the refusal that remains is the one that matters — two runs in the same
slot. A run that finds a live lock is refused and writes nothing, so the live
run's record, its queue and its branches stay its own; a lock whose owner is not running any more is taken over
and the takeover is announced, because a run killed with a signal no trap can catch leaves its lock behind, and
a tombstone would refuse every run after it. The state names the process that wrote it, so the report tells a
run that was killed from one that is still going instead of printing a budget left for a run that is spending
nothing, and it names the item it is working on and the phase it last recorded — `.current`, the first line
`state.sh show` prints — so a state kept from a killed run says which item was in flight instead of a phase
alone, and every step the run records is attributed to that item rather than to `0` (#263). Measured 2026-10-22: the run that started at 18:46 was killed at 19:19 with its round-2 review
unanswered, and the run that started at 19:34 replaced its state, merged its unfinished item into `main`, closed
it and was refused at the lock two minutes into a 240-minute budget.

What the report says about the **epic** a run's items belong to (issue #920): the item's record named its class, its
change and its spend, and the epic is never itself worked — the screen refuses a container, so its children carry all
the work — which left a run that worked six children of one epic with six rows and nothing saying they were one epic's
work. Measured on the run of 2026-11-14T12:19:45Z: #899–#904, six children of epic #906, each recorded `skipped`, and
the 4.97 M tokens and 529.364 s of their own wall they cost was reachable only by summing `.items[]` by hand
(`jq -r '[.items[]|select(.issue>=899 and .issue<=904)] | map(.metrics.wallSeconds)|add' .pi/issue-loop/runs/2026-11-14T12:19:45Z.json`;
the issue quotes 25 m 31 s for the same six and the state this tree holds for that run says 8 m 49 s, so the figure
printed here is the one the command gives). The tracker's `parent` link
is read by the pre-screen's own fetch (`loop_issue_json` asks for it beside `issueType`, so it costs no second call),
written beside the item's class in the queue and copied into the item's record by `state.sh done`, and the report's
`by epic:` line groups the run's items by it: `epic #N: m of n children closed · <tokens> · <wall>`, one group per
epic and a count of the items in none. `n` is the run's children of that epic and not the epic's own count, because
the report reads the state and git and never the tracker; a figure no child reported prints `-` with its reason, not
the zero a sum of nothing would read as.

The yield line says which of those closures the run **worked** (issue #1065): `closed N · of which adopted M` —
printed by the report's three endings, by the run report and by the live `show` — and the item table's outcome column
reads `adopted` where the item is one. An adoption is a closure the run made by landing a branch an earlier attempt
left: no child, no spend, and counted as a plain closure it made a run that spent nothing on half its closures print
the same shape as one that spent on all of them. Measured 2026-11-23 over `.pi/issue-loop/runs/2026-11-20T09:58:14Z.json`:
that state reports `closed 4`, and two of the four (`#978`, `#900`) are adoptions whose rows printed `done` with `-`
where wall, tools and tokens would be — 44.8 Mtok a closure over the four, 89.5 Mtok over the two the run authored.
`M` is read from the fact `done --adopted yes` records and never derived from the spend: a dash means *not measured*,
and an authored closure under a provider that streams no usage carries the same one (the provider
`report#zeroUsagePrintsDashNotZero` exists for). A record written before that field existed reports `of which adopted
0` and keeps reading `done` in its row, so no state is rewritten to be read.

The line also prices a landing (issue #1077): `tokens per landed item X` after `of which adopted M`, printed by the
report's three endings and by the live `show`, `X` the run's own
items' tokens divided by `closed`. The numerator is the sum the item table's `tokens` column and the `by epic:` line
already take — `input + output + cacheRead + cacheWrite` per item, over every item that reported one, landed or not —
because the price of a landing is what the run paid to make one; the denominator is `closed` as the line counts it,
adoptions included. It prints in Mtok as `by epic:` prints its sums, and `-` — not `0` — where the run landed nothing
or no item reported tokens. The division the paragraph above does by hand is that figure, and the command that takes
it from a state file is

    jq -r '([.items[].metrics.tokens // empty | .input + .output + .cacheRead + .cacheWrite] | add)
           / ([.items[] | select(.result == "done")] | length)' .pi/issue-loop/runs/<run>.json

whose arithmetic the case `report#theYieldLinePricesALanding` asserts over two items of 1 000 000 tokens each with
one closure — `2 Mtok`, the run's own items over its landings. It is a ratio over the run's own items and not a
quality measure of what they shipped: a run of cheap items and a run of expensive ones are not comparable from this
line alone.

The land queue names only a branch a caller may land (issue #1765): the report reads branches from the local
repository, so a branch the forge does not hold is wip nobody may land — `git ls-remote --exit-code --heads
origin refs/heads/<branch>` must find it — and a branch whose item already landed on the base is superseded, a
commit on the base naming that item (`(#N)`) being the landing a competing branch may not replace. A published
branch whose item has not landed on the base is still named as a landing, exactly as before.

The parked record of a dirty submodule is taken against that module's `HEAD`, never against its index. When the run
starts on a kept worktree, `park_dirty_submodules` (`tools/loop/run.sh`) writes each module's tracked difference with
`git -C "$sub" diff HEAD` and copies the module's `?? ` rows whole beside the patch, because no `git diff` against any
object carries an untracked file. `git diff` without the object compares the working tree with the **index**, so a
child that staged its work inside the module left that work in neither half of the record: #1787 was archived, and
closed, on a patch its own staged test was missing from, and the test went with the worktree (issue #1864).

## §8 The human lane


The lane is everything the mechanism must not decide: a design question, a conception, a taste call, a
bound nobody can falsify, a choice between two defensible fixes.

```
the loop hits a question it must not answer
   -> stop the item, keep the branch and the unarchived change, post ONE prepared comment:
        the question in a sentence · the options with their consequences
        what is already PROVEN: root cause, the failing case, the specification passage
        what is already WRITTEN: the change, the branch, the diff
        what the answer unblocks
   -> mark it awaiting a decision; take the next candidate, or stop if the cap is reached
a person answers (label or comment)
   -> the item returns to the queue and the run RESUMES from the recorded phase
```

The lane is a **sibling workflow over the same tracker**, not a phase of the loop, because it is
interrupt-driven while the loop is a batch. But there are exactly two places the loop meets it: the cap
that stops a run when decisions pile up, and the mid-item escalation. **A pile of open decisions stops the
run** rather than feeding it — the failure the lane exists to prevent is a machine producing more work while
nothing gets decided.

One consequence from experience, and the reason the escalation carries evidence: **conceptual questions
appear during implementation, not only at triage.** A lane that only sees items before they are started
loses exactly what the work already established.

**The answer records what the fork's own recommendation would have answered** (issue #1170). The escalation
comment that poses the fork may carry the outcome its recommendation names on a `<!-- recommend: <outcome> -->`
line — the recommendation recorded where the fork is made — and `tools/issues/answer.sh` transcribes it into the
answer comment as three shadow lines: what would have fired, what it would have answered, and what the person
did. That is how the disagreement rate between the rule and the person is read off the tracker rather than by
regenerating the sheet of every item that ever awaited a decision, a sheet being a session artifact archived
nowhere. Nothing reads the lines back — no label, status or queue listing changes because of them — and an
answer given in the tracker's own UI carries none, so it falls out of the sample. `--recommended <outcome>`
states the outcome for a fork whose escalation carries no marker, and wins over the marker, because the sheet
in the answerer's hand is the later reading of the same recommendation.


