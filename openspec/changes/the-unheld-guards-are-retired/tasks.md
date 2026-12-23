# Tasks — retire what the census unholds, one owner at a time

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate for every task:
`bash tools/loop/tests/loop-selftest.sh --files tools/loop/<owner>.sh` while iterating, one **full** run before the
change is complete (~28 min, so exactly once). No Gradle build is owed (`guidelines/Build.md` §2, the scope block).

**Precondition**: `loop-guards-with-no-open-patron` archived with a "closed patron" share above its 10 % threshold.
If it archived as not-needed, this change does not start and its item is closed with that reason.

## 1. The record

- [ ] 1.1 `tools/loop/retired.tsv`: the header row and the column rules (`date`, `issue`, `phrase`, `where`, `why`,
  `case`), empty of data. Satisfies `A retirement carries its reason and its case`.
- [ ] 1.2 Case `census#anIncompleteRowFails` (a fixture row missing each column in turn) and
  `census#aRetiredPhraseThatComesBackFails` (a fixture file carrying a phrase its row says was retired). Both declare
  `# files: tools/loop/retired.tsv tools/loop/tests/fixtures/`.

## 2. The retirements, one owner per task

Each task retires that owner's unheld guards — a guard whose patron item is closed **and** whose refusal phrase no
case body carries — with a row each, and removes or re-points the case that owned it. **A guard whose retirement would
need a case's assertion changed is not retired**: file it and leave it.

- [ ] 2.1 `leftovers.sh`'s unheld guards. Verify: `--files tools/loop/leftovers.sh` green, case count recorded.
- [ ] 2.2 `evidence.sh`'s unheld guards.
- [ ] 2.3 `child.sh`'s unheld guards.
- [ ] 2.4 the entry file's unheld guards.
- [ ] 2.5 `shared.sh`'s and `lib.sh`'s unheld guards — last, because a guard here is one every other file leans on.
- [ ] 2.6 Case `census#aRetirementWritesOneRow` and `census#aRetirementNamesItsCase`: one row per retirement, and each
  row naming the case it removed or re-pointed. Case `census#aRetirementThatWouldChangeAnAssertionIsRefused`: the
  fixture that proves the rule is enforced, not merely written.

## 3. Documents and evidence

- [ ] 3.1 `guidelines/BuildGate.md` §2a names the retirement record as the evidence that the engine shrank.
- [ ] 3.2 `guidelines/Backlog.md` §7 states the retirement rule beside the census's three numbers. Verify
  `bash tools/check-doc-routes.sh`.
- [ ] 3.3 Record the shrink in the change's evidence: `wc -l` per owner file and the suite's case count before and
  after, and the number of rows against the census's three counts.

## 4. Verification

- [ ] 4.1 One full suite run at the end, green, with its case count and wall time recorded.
- [ ] 4.2 Revert-check for the record's completeness: delete the `phrase` cell of one row and
  `census#anIncompleteRowFails` must fail; restore, forced green.
- [ ] 4.3 Revert-check for the coming-back rule: re-add a retired phrase to the file its row names and
  `census#aRetiredPhraseThatComesBackFails` must fail; restore, forced green.
- [ ] 4.4 Revert-check for the case rule: retire a guard without touching its case and
  `census#aRetirementNamesItsCase` must fail; restore, forced green.
- [ ] 4.5 File every unrelated defect this work finds with `.pi/skills/create-issue` — including each guard the
  assertion rule forbids retiring.
