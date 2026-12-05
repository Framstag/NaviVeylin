# Fix: a derived answer is a predicate class, not the caller's verb

- LOOP-ROUTE: guidelines/Backlog.md §5

## Why

**Observed.** The answer path takes its outcome from the verb the caller typed. `tools/issues/answer.sh:114` is the
transition itself — `case "$outcome" in park) … continue|device) … retire) …` — and `$outcome` is set only by the
four verb flags (`--continue`, `--device`, `--park`, `--retire`); `tools/issues/answer.sh:50` then makes
`--decision <text>` mandatory for every outcome. So an outcome the item's own record already settles has no path
into the tool: it is asked of a person, which is the folklore #194 and the state-without-its-reason #192 the answer
verb exists to end.

**The mechanism, in one sentence.** Every outcome of an answer is read from the caller's verb — `answer.sh:114`
transitions on a `$outcome` only the four flags write — so a record the tree settles (an archived change, an absent
path, an open item) can only be answered by a person retyping what the record says.

**The absence, with its pointer.** On the base commit neither the flag nor the class existed: `tools/look.sh '\-\-derive'
--path tools/issues` answered `LOOK: 0 matches in 0 files`, and so did `tools/look.sh 'issues_derive_answer' --path
tools/issues` — the two absences this change fills, measured before the first production line.

## What Changes

The seam only, in this child. `issues_derive_answer` in `tools/issues/lib.sh`, beside
`issues_citation_class` and the citation helpers: it holds the three clauses a derived answer is decided by, in the
order they are read — `retire` (the change the record names is archived under `openspec/changes/archive/` with a green
gate tally that change's evidence carries), `continue` (a path the record names is absent from the tree, by the
classifier `tools/issues/resolve-stale.sh` already reads for its citations) and `park` (the `#N` the record names is an
item the tracker still holds open) — and it answers the first of them whose predicate holds, reporting the verdict of
all three. The seam **registers no predicate**, which is the state this change's case proves: every `--derive` call
refuses, exits 3, writes no comment and no state, and its refusal names all three clauses. The three sibling children
fill it, one predicate each. `answer.sh` gains the flag, refuses `--derive` beside a verb (the verb says a person
judged the outcome; the derived path exists because nobody did), and writes the derived answer through the one writer,
with its verdicts on a marker beside the park's own mark.

**The record it reads.** The item's own — the escalation it carries, then the decision a person typed beside it. The
answer's marker and the park's mark are already one home (`tools/issues/lib.sh:454-461`) and the queue reads the same
two (`tools/issues/decisions.sh:126-141`), so a derived answer's marker lives on that same home and its comment goes
through the same writer, `tools/issues/update.sh`, or neither reads it (`openspec/specs/decision-queue/spec.md:210`).

**The red test.** `answer#deriveRefusesWhenNoPredicateHolds`
(`tools/issues/tests/issue-tooling-cases.sh`), red on the base commit `1fb7b097` — `evidence/red-on-head.log`, taken
with this change's case and fixture in the tree and the base commit's `answer.sh` **and** `lib.sh` under test:
`FAIL answer#deriveRefusesWhenNoPredicateHolds`, because the base's `answer.sh` refuses `--derive` as an unknown
argument (exit 2, one line) where the class's refusal is exit 3 naming three clauses.

**Surface.** `tools/look.sh 'ISSUES_ANSWER_PREFIX|ISSUES_PARK_MARKER|issues_citation_class'` names the answer's shape
and the classifier the class sits beside: 3 hits in `tools/issues/lib.sh`, 1 in `tools/issues/answer.sh`, 1 in
`tools/issues/decisions.sh`. The cases and fixtures that assert the answer path are the eleven `answer#*` cases
(`tools/issues/tests/issue-tooling-cases.sh:132-141` in the index, `:320-329` in the dispatch) and the scenario
`tools/issues/tests/fixtures/scenarios/decision-queue/issues.json` they read; this change adds two of the eleven and
one scenario, and rewrites none.
