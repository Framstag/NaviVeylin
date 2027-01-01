# Tasks — the factory measures itself

## 1. The proof a change carries is mechanical

- [ ] 1.1 `tools/sensors/metrics/diff-coverage.sh` + a `diff-coverage` row: the new-line share of a merged diff,
  derived from the Kover/JaCoCo XML the coverage row already consumes, bound `below-floor 80`, `consecutive 2`,
  fingerprint `module`; the row's body names the paths whose new lines are uncovered.
- [ ] 1.2 `tools/loop/evidence-check.sh` gains class **C7 freshness**: every cited `path:NN` is dated at or after
  `git log -1 --format=%ct -- <path>`, refused with the path and the following commit on the line.
- [ ] 1.3 `tools/check-falsification.sh` + `tools/tests/check-falsification-selftest.sh`: a change that adds a
  guard test must cite a red-then-green pair (mutation text, failing case id, both run ids); a revert-check task
  with no pair is refused before archive. Case `falsification#aGuardWithoutARedIsRefused`.
- [ ] 1.4 `tools/sensors/metrics/archived-case-drift.sh` + an `archived-case-drift` row: resolve every
  `**Case**:` name under `openspec/changes/archive/**/specs/**` against `tools/case-harnesses.json`; bound `> 0`,
  `consecutive 2`, fingerprint `kind`.

## 2. The loop measures its own outcome

- [ ] 2.1 `tools/sensors/metrics/review-escape.sh` + a `review-escape` row: items closed by a reviewed change and
  reopened or re-fixed within the declared window, per class and per review shape (`--review`, pre-gate review);
  bound `> 5` percent of a class's closures, `consecutive 2`.
- [x] 2.2 `tools/sensors/metrics/flake-rate.sh` + a `flake-rate` row: one case red then green on one commit under
  test, from the item events and CI's run for that commit; bound `> 0` per week per case, `consecutive 1`,
  `maxFilings 3`, `class bug`. Landed: the row reads the gate logs of the item archive (`.pi/issue-loop/items/*/gate*.log`)
  plus every log of the same shape named in `SENSORS_GATE_LOGS`, keys the tree by `LOOP-GATE-TREE: head=` **and**
  `diff=` so two items of one run are not each other's flakes, and files one condition per case
  (`evidence/red/flake-aCaseThatFlipsOnOneTreeIsReported.txt`, `evidence/green/flake-aCaseThatFlipsOnOneTreeIsReported.txt`).
- [ ] 2.3 `tools/sensors/metrics/gate-retries.sh` + a `gate-retries` row: gate-run count per item, bound "items
  with three or more runs > 5 percent of the run", `consecutive 2`, `maxFilings 5`.
- [ ] 2.4 `tools/sensors/metrics/fix-recurrence.sh` + a `fix-recurrence` row: a closed bug's cause fingerprint
  reappearing in a new bug within the window; bound `> 2` per month, `consecutive 2`.
- [ ] 2.5 `tools/sensors/metrics/item-spend.sh` + an `item-spend-outlier` row: an item's spend against its
  class's median, bound `3` as `baseline-multiple`, `consecutive 1`.

## 3. The person's queue is aged, and the auto-answer set widens on agreement

- [ ] 3.1 `tools/sensors/metrics/decision-age.sh` + a `decision-age` row: the oldest open item carrying the
  profile's decision label, and the count past the bound; bound `> 72` hours, `consecutive 2`.
- [ ] 3.2 `tools/sensors/metrics/shaping-age.sh` + a `shaping-age` row: the same over the shaping label, bound
  `> 7` days, `consecutive 2`; the body quotes `tools/issues/shaping.sh`'s own extraction of the verdict.
- [ ] 3.3 `tools/check-decision-shadow.sh` + a self-test: every answered sheet carrying `Shadow-would-have-answered:`
  must agree with the outcome the person chose, and a disagreement refuses the class it was recorded in — the
  precondition `tools/tooling.json` `decisionScores.autoAnswer.outcomes` is widened on.

## 4. The factory's machinery is checked

- [x] 4.1 `tools/check-review-tier.sh` + `tools/review-tiers.tsv`: classify a diff's paths (through the
  path→rules map `tools/doc-routes.json`) into the declared tiers and assert that a tier-1 path was given a
  reviewer round; `tools/loop/review-arm.sh` records the tier on the report. Cases
  `review-tier#aLowRiskPathSetNeedsNoReader`, `review-tier#aHighRiskPathWithoutAReaderIsRefused`. Landed: the
  checker takes its two paths from `tools/tooling.json` (`reviewTiers`, `docRoutes`) and refuses a table defect — a
  tier that is neither 0 nor 1, a row with no reason, a row no tracked path reaches, a tier-1 row no route reaches,
  a table declaring no tier-1 row; the three root build files the table names as tier 1 were routed
  (`*.gradle.kts`, `gradle.properties`) rather than demoted. `review_round_tier` in `tools/loop/review-arm.sh`
  records the round's tier as the `review-tier` event beside the round it read, declared in
  `tools/loop/events.tsv`. `tools/tests/check-review-tier-selftest.sh` holds the cases and
  `tools/tests/check-review-tier-mutations.json` is the revert-check: the tier-1 row commented out, case two red,
  restored, green.
- [ ] 4.2 `tools/check-prompt-fence.sh` + self-test + mutation that unfences one field: every tracker-derived
  value in `tools/loop/prompts/*.md` and at every interpolating site appears inside a delimited field. Case
  `fence#anUnfencedTrackerFieldIsRefused`.
- [ ] 4.3 `tools/check-arm-write-preconditions.sh` + self-test: every `tools/loop/*-arm.sh` that writes to the
  tracker sources `lib.sh` and applies the write preconditions before its first write. Case
  `arm#anArmWithoutThePreconditionIsRefused`.
- [ ] 4.4 a `sensor-liveness` row: a declared row with no measurement inside the window, bound `> 60` days,
  `consecutive 1`, `class bug` — the report's stale line becomes an item.
- [ ] 4.5 a `prompt-size` row shape read once per skeleton under `tools/loop/prompts/`, each against its own
  recorded figure, `consecutive 2`.

## 5. The shipped specification set is validated

- [ ] 5.1 `tools/check-spec-validity.sh` + `tools/tests/check-spec-validity-selftest.sh` + a
  `check-spec-validity-mutations.json`: strict-validate every spec under `openspec/specs/**` and every open delta,
  and add the three classes the CLI cannot see — a delta creating a capability with no `## Purpose`, a `MODIFIED`
  block omitting a scenario the shipped spec still carries, and a requirement with no scenario.
- [ ] 5.2 `.github/workflows/build.yml`: the offline gate's step list gains the step beside "Check OpenSpec
  artifact hygiene", and `tools/tooling.json` names the check.

## 6. Documentation and routing

- [ ] 6.1 `tools/sensors/sensors.json` gains the nine rows; `tools/sensors/tests/sensor-cases.sh` gains one case
  per row proving its bound fires and its fingerprint is the condition.
- [ ] 6.2 `guidelines/BacklogTooling.md` §9 gains the rows' table entry; `guidelines/BuildGate.md` §2a names the
  review tier; `guidelines/BuildEvidence.md` §4d names `flake-rate` as the row that reads a red run's attribution;
  `guidelines/Backlog.md` section 7 names the two queue ages.
- [ ] 6.3 `tools/check-doc-routes.sh` passes over the new references, and `tools/check-portability.sh` passes with
  the new scripts (no project value in a new engine file).

## 7. Before archiving

- [ ] 7.1 Drop `specs/factory-self-measurement/` before this change archives: the requirement it carries is already in
      `openspec/specs/factory-self-measurement/spec.md`, written there when the change archived on 2026-12-15, so
      archiving it a second time would append it again. Archive with `openspec archive the-factory-measures-itself`
      after `git rm -r openspec/changes/the-factory-measures-itself/specs`.
