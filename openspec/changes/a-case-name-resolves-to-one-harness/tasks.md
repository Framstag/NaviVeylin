# Tasks — the case-name traceability check

Spec: `change-readiness` (delta `specs/change-readiness/spec.md`). Gate: the new self-test
`bash tools/tests/check-case-names-selftest.sh` (offline) plus `bash tools/check-case-names.sh` on the committed
tree, and one full `bash tools/loop/tests/loop-selftest.sh` **only if** a task renames a case there. No Gradle build
is owed — no compiled file changes (`guidelines/Build.md` §2, the scope block).

Depends on `run-sh-is-split-along-the-stream` and `loop-protocol-core-in-java` (both edit the case lists this
registry declares), and on the epic `#895`.

## 1. The registry

- [ ] 1.1 `tools/case-harnesses.json`: one row per harness — `id`, `list` (a file path for the bash suites, a command
  for the Java cases), `groups`, `surfaces`. Four rows: `loop` (`tools/loop/tests/loop-cases.sh`,
  `LOOP_SHELL_CASES`), `sensors` (`tools/sensors/tests/sensor-cases.sh`), `issues-core`
  (`tools/issues/core/Cases.java`, listed by `Cases --list`), `gradle` (the test source names of `app`, `auto`,
  `core`, `buildSrc`). The row's comment says a group two harnesses claim is *declared*, not forbidden.
  Verify: the check of 2.1 reads all four and prints `harnesses=4`. Satisfies `A shared group is declared`.
- [ ] 1.2 Record the baseline on the committed tree in the change's evidence: 1252 `**Case**:` lines, 597 distinct
  names, 572 harness names, `unresolved=0`, `unclaimed=69` for the loop suite, `run` and `report` claimed twice.

## 2. The check

- [ ] 2.1 `tools/check-case-names.sh`: forward direction — extract every `**Case**:` name from
  `openspec/specs/**/spec.md`, resolve it against the registry, refuse an unresolved name and a name two harnesses
  list. Backward direction — count the harness names no spec names. One verdict line
  `CASE-NAMES: ok unresolved=0 harnesses=4 unclaimed=69` or `CASE-NAMES: refused …`, `--json` carrying both lists,
  exit 0/1. Reads no sentence for meaning. Satisfies `A scenario's case name resolves to exactly one harness` and
  `A case no scenario claims is reported as a number`.
- [ ] 2.2 Refuse a registry row whose `list` is absent (`traceability#aRowWhoseListIsAbsentIsRefused`), so a harness
  cannot silently leave the resolution set.
- [ ] 2.3 `tools/tests/check-case-names-selftest.sh` with the `traceability#` cases and fixtures: a fixture spec
  naming a loop case, one naming a sensors case, one naming a Gradle case, one naming nothing, one naming two
  harnesses' shared name, a spec whose prose mentions a case-shaped name outside a `**Case**:` line, a scenario with
  no `**Case**:` line, a registry with a missing list, and a harness whose every case is unclaimed.
  Verify: each case runs offline in under a second with no tracker and no build.
- [ ] 2.4 Rename the sensors suite's `run#dryRunTouchesNothing` (no spec and no requirement names it), so the one
  duplicate is gone in the same change that begins refusing duplicates. Verify: `bash tools/sensors/tests/sensor-cases.sh`
  green and the check's `unresolved=0`.

## 3. Wiring, so it is not a tool nobody runs

- [ ] 3.1 `tools/tooling.json`'s `checks` map gains `caseNames`, the way `changeReady` and `glossary` are there, and
  `tools/check-portability.sh` must still pass (no path hard-coded into a tool).
- [ ] 3.2 `.github/workflows/build.yml`'s artifact-hygiene step runs `bash tools/check-case-names.sh`. Verify: the
  step's own run on the committed tree prints `ok`.
- [ ] 3.3 State in the change's report that the check is **not** in the loop's gate and why (a spec-wide invariant
  must not redden an item's gate; the loop's selection names no spec).

## 4. Documents

- [ ] 4.1 `guidelines/BuildTests.md` §6 gains the rule: a scenario names a case that resolves to exactly one
  harness, a shared group is declared, an unclaimed case is a number and never a refusal — with the two commands
  that re-take it. Verify `bash tools/check-doc-routes.sh`.
- [ ] 4.2 `guidelines/Backlog.md` §6 names the unclaimed-case count beside the readiness verdict a tier-B finding
  needs, so both numbers a filing path quotes have one home.
- [ ] 4.3 Confirm no capability was created, so `tools/feature-list/specs.json` needs no row — and say so in the
  change's report (`bash tools/gen-feature-list.sh` unchanged).

## 5. Verification

- [ ] 5.1 `bash tools/check-case-names.sh` on the committed tree: `ok`, with the four counts recorded.
- [ ] 5.2 Self-test green with its case count and wall time.
- [ ] 5.3 Revert-check for the resolution rule: remove one case name from the loop suite's list while a spec still
  names it, and `traceability#aNameNoHarnessRunsIsRefused` must fail; restore, forced green.
- [ ] 5.4 Revert-check for the duplicate rule: put `run#dryRunTouchesNothing` back into the sensors list and
  `traceability#aDuplicateFullNameIsRefused` must fail; restore, forced green.
- [ ] 5.5 Revert-check for the absent-list rule: point one registry row at a path that does not exist and
  `traceability#aRowWhoseListIsAbsentIsRefused` must fail; restore, forced green.
- [ ] 5.6 Revert-check for the no-refusal rule: make an unclaimed case exit 1 and
  `traceability#anUnclaimedCaseNeverRefuses` must fail; restore, forced green.
- [ ] 5.7 File every unrelated defect this work finds with `.pi/skills/create-issue` — including any name whose
  resolution is only accidental.
