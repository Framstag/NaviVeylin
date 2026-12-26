# Tasks

- [x] 1.1 The worker prompt states the `<!-- decision-scores -->` block a `LOOP-DECISION` owes when
  `LOOP-RECOMMENDS` names `park` or `retire`, with the bracket each row's outcome implies.
- [x] 1.2 `answer_what_the_rule_settles` performs the transition the sheet's recommendation names
  (`--park`, `--retire --evidence <rows>`) instead of `--recommended` alone.
- [x] 1.3 A candidate whose last comment already carries an answer is passed over.
- [x] 2.1 The case `run#aSheetTheArithmeticSettlesIsAnswered` — red on the base, green here.
- [x] 2.2 The mutation record for the performed-transition clause (`1749.1`, red then green again). The record
  written for the answered-once clause went **green under its own mutation** — the case passed with the clause
  removed, so it was redundant (the rule reads the last comment, and after the answer that comment is the answer),
  and the clause and its record were both dropped: falsified rather than kept as a branch no case can redden.
- [ ] 3.1 The gate: the fast tier in full, rule routes and doc routes. Portability, OpenSpec hygiene, the record
  set and the case ran green on this branch.
