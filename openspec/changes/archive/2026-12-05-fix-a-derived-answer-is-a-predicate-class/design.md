# Design — a derived answer is a predicate class, not the caller's verb

- LOOP-ROUTE: guidelines/Backlog.md §5

## Root cause

`tools/issues/answer.sh:148` performs the transition the outcome names:

```
case "$outcome" in
  park) …
  continue|device) …
  retire) …
esac
```

Before this change `$outcome` was written by one place only — the four verb flags in the argument loop
(`answer.sh:44-47`) — and `answer.sh:63` made `--decision` mandatory before any of that; the guard stays, conditional on
`--derive`. The outcome therefore could not come from the item: it could only come from a person. A record that settles
its own outcome (an archived change, an absent path, an open item) had nothing to call, so the queue asked a person a
question the tree already answered.

## The single fix

One class in `tools/issues/lib.sh`, beside `issues_citation_class` and its helpers (`:1255`), and one flag in
`tools/issues/answer.sh` that calls it:

- `ISSUES_DERIVE_CLAUSES` — the three clauses, in the order they are read, as `<outcome>:<the clause the record must
  meet>`. The clause text is part of the seam, not of a predicate, because the refusal a record that meets none has to
  name all three, and the seam registers none of them yet.
- `ISSUES_DERIVE_PREDICATES` — the registry: the outcomes whose predicate is registered. **Empty in this child**, so
  no predicate holds and every `--derive` refuses; each sibling child appends its own outcome and writes
  `issues_predicate_<outcome>` beside it.
- `issues_derive_answer <record> <the item's own number>` — answers one line, `outcome<TAB>decision<TAB>evidence<TAB>
  verdicts`, the outcome `-` when nothing holds, and `verdicts` carrying `retire=holds`, `continue=failed: <clause — no
  predicate is registered for it yet>`, `park=failed: …` in the clause order. A registered predicate returns
  `holds<TAB>decision<TAB>evidence` or `failed<TAB><the clause it failed on>`; the class asks every predicate it is
  reached by, and stops at the first that holds.
- `ISSUES_PREDICATE_MARKER` (`<!-- predicates: … -->`) — beside `ISSUES_ANSWER_MARKER` and `ISSUES_PARK_MARKER`
  (`:454-461`), because an answer's shape has one home and both readers of it are already bound to that home.

`answer.sh` gains `--derive`; the record it hands the class is the item's own comment thread, oldest first —
`[(.comments // [])[] | .body // ""] | join("\n")` — which is the escalation it carries followed by the decision a
person typed beside it. On a refusal (outcome `-`) it prints the three verdicts to stderr and exits
`ISSUES_EXIT_POLICY` (3) **before** the comment write, so nothing is written. On an outcome it performs the same
transition the verb performs, because the outcome is now a variable the class wrote rather than the flag, and its
comment carries the predicates marker beside the park marker (the existing `[ "$outcome" = "park" ]` line therefore
marks a derived park too — the queue reads a park by the mark, `decisions.sh:126-141`).

`--derive` beside any of the four verbs, or beside `--decision`, is refused as a usage error: one call names one
answer, and the verb says a person judged the outcome the derived path exists to stop judging.

## Blast radius

- `tools/issues/lib.sh` — one section added (the three clauses, the empty registry, the registration test, the class,
  the marker constant). Nothing existing changes.
- `tools/issues/answer.sh` — the flag, two guards, the record read, the derive block, the marker line, the JSON's
  `outcome`/`predicates` fields. The typed path keeps the outcome and the writes it has today.
- `tools/issues/tests/issue-tooling-cases.sh` — two cases (`answer#deriveRefusesWhenNoPredicateHolds`,
  `answer#deriveRefusesBesideAVerb`), the index and the dispatch rows.
- `tools/issues/tests/fixtures/scenarios/derive/issues.json` — one item carrying the decision label whose record names
  nothing checkable.
- `guidelines/Backlog.md` §5 — one rule bullet, with the route this change prints.

No compiled file, no Gradle module, no device surface.

## Rollback

Revert the diff. `--derive` is a new flag and no typed path changes: without the flag `outcome` is still the verb's and
the transition, the comment and the JSON are the numbers they are today. The predicates marker is a comment line no
reader requires — `decisions.sh` reads `ISSUES_ANSWER_PREFIX`, `ISSUES_ANSWER_MARKER` and `ISSUES_PARK_MARKER`, all
unchanged, so an archived answer still lists as it does now.

## Alternatives the evidence eliminated

- **Deriving on the `--retire`/`--park` verbs themselves, with no new flag.** Then a record that does not entail the
  verb the caller typed is either refused (a typed verb silently degraded into a request) or answered as typed (the
  judgement the path exists to remove). The two have different proofs — a person's and a predicate's — so they are two
  calls, and a call carrying both is refused.
- **A model judging which outcome the record entails.** A reader who disagrees must be able to re-run the decision;
  a model's judgement is not reproducible from the record, which makes the answer arguable instead of checkable.
- **Reading the item's body.** The escalation is a comment the run wrote after the body, and the body still states the
  question that escalation settled. The record is the comment thread, in the order it was written.
- **Registering the predicates in this child.** Three predicates in one diff is three mechanisms under one case, and a
  red case that says "every `--derive` refuses" would prove none of them: the seam owns the clause list, the registry,
  the refusal and the marker, and each sibling owns one clause's answer.
