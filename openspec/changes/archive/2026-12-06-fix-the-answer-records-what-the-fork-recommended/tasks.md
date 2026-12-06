# Tasks — #1170, the answer carries what the fork's recommendation would have answered

## 1. The record (`tools/issues/lib.sh`, `tools/issues/answer.sh`)

- [x] 1.1 `lib.sh` names the three shadow prefixes and the marker a fork's escalation carries
      (`ISSUES_RECOMMEND_MARKER`, `<!-- recommend: <outcome> -->`), and `issues_recommendation_of <comment-json>`
      reads one of the four outcomes off that line, or the empty string. Verification:
      `answer#theForkRecommendationIsReadFromItsEscalation`, which reads `device` off the fixture's escalation.
- [x] 1.2 `answer.sh` reads the recommendation from the same escalation comment it reads the question from, unless
      `--recommended <outcome>` states one, which wins over the marker. Verification:
      `answer#theStatedRecommendationWinsOverTheMarker`.
- [x] 1.3 The answer comment carries `Shadow-would-have-fired`, `Shadow-would-have-answered` and `Shadow-answered`,
      in that order, after the decision line and its markers, before the state changes. Verification:
      `answer#theShadowLineRecordsTheRuleAndThePerson` reads the comment's call and its order against the edit's.
- [x] 1.4 An answer with no recommendation recorded writes `fired: no` and `would-have-answered: none` rather than
      leaving the lines out, so an unshadowed answer stays in the sample's denominator. Verification:
      `answer#aShadowWithNoStatedOutcomeRecordsNoFiring`.
- [x] 1.5 A `--recommended` value outside continue, device, park and retire is a usage error that writes nothing.
      Verification: `answer#aShadowOutcomeOutsideTheFourIsRefused`, which asserts exit 2 and an empty call log.

## 2. The rule's own text (`guidelines/Backlog.recipes.md`)

- [x] 2.1 §8 states the record: the marker, the three lines, the `--recommended` override, that nothing reads them
      back, and that a UI answer carries none. Verification: the route line above resolves against §8's heading
      (`tools/look.sh '^#{2,3} ' --path guidelines/Backlog.recipes.md`), and the paragraph names the tooling it binds.

## 3. The fixture (`tools/issues/tests/fixtures/scenarios/decision-recommended`)

- [x] 3.1 One scenario whose escalation comment carries `<!-- recommend: device -->` and whose item carries
      `agent/needs-decision`, so the marker path is exercised against the real wrapper. Verification: the two marker
      cases run against it and would fail against an escalation without the line.

## 4. The measurement

- [x] 4.1 The whole shell suite stays green with the delta in place: `bash tools/issues/tests/issue-tooling-selftest.sh`
      — 201 cases. Verification: `evidence/green-on-change.log`.
- [x] 4.2 The new cases fail with the production change removed, which is the case that must fail:
      `bash tools/mutate.sh --mutations tools/issues/tests/shadow-mutations.json` — three mutations, each red on its
      own case and green again after the restore. Verification: `evidence/revert-check.log`.
- [x] 4.3 The mutation set is in the registry the gate runs: `tools/issues/tests/shadow-mutations.json` with its
      `LOOP_GATE_SUITES` entry, so `tools/mutate.sh --mutations … --list` runs with the suite that owns
      `tools/issues/**`. Verification: the entry in `tools/loop/loop.conf`, and the gate's own `--list` tally.
