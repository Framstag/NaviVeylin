# Tasks — bounds, spend and budget behind the core

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate for every task:
`bash tools/loop/tests/loop-selftest.sh --files tools/loop/…` while iterating, one full run before the change is
complete. No Gradle build is owed (`guidelines/Build.md` §2, the scope block).

Depends on `loop-protocol-core-in-java` (compile path, digest cache, second case source, verb dispatch).

## 1. `bounds`

- [ ] 1.1 `Bounds.java`: (role, item class) → `{key, value, fired}` through the three key shapes (role, role-with-class,
  the plain default). **Java** case `core#theBoundResolutionIsOneAnswer` walks the matrix: each role × each class ×
  set/unset, plus the fallback chain and an empty value that must not be read as `0`. Satisfies
  `The bounds, the spend and the budget are read by the one typed core`.
- [ ] 1.2 The five shell readers (`child_cap`, `child_turn_bound`, `child_context_bound`, `child_checks_bound`,
  `child_agent_cmd_key`) call the verb; the printed lines that name a bound keep their text. Verify: the existing
  `run#…` bound cases green with no case body changed.
- [ ] 1.3 Record the before/after `grep -c 'jq '` for the files 1.2 touches.

## 2. `spend`

- [ ] 2.1 `Spend.java`: one fold per item's stream → turns, tokens, context worst case, tool calls, per role and per
  phase, the share after the first gate, and a `rotation` field. **Java** case `core#theSpendIsFoldedOnce` over a
  fixture stream, and `core#aRotatedStreamIsALowerBound` over a rotated one.
- [ ] 2.2 `report.sh`'s spend lines read the verb; the lines are byte-identical on a fixture stream. Verify: a saved
  report from before the change and one after, compared with `diff`.
- [ ] 2.3 The report's line gains the rotation note where `spend` names one, using the wording the rotated child
  stream already uses.

## 3. `budget`

- [ ] 3.1 `Budget.java`: the arithmetic behind `state.sh next` — the item cap, the deadline, the refusal streak, the
  remaining-time floor, the quota hold — answering `{decision, reason, item, resume-at}`. **Java** case
  `core#theBudgetDecisionIsOneObject` with a fixture per stop condition and per continue case.
- [ ] 3.2 `state.sh next` prints what it printed and returns 0/3/6 from the object. Verify:
  `state#nextHonoursEveryStopCondition` and the hold cases green with no case body changed.
- [ ] 3.3 Shell case `core#theExitCodesAreUnchangedByTheseVerbs`: one run with the three verbs behind the scripts,
  asserting every exit code and `resume-at` in the hold's text.
- [ ] 3.4 Shell cases `core#oneCallPerPhase`, `core#noCaseNeedsANewBoundary`.

## 4. The vocabulary

- [ ] 4.1 Shell case `core#theVocabularyIsSpelledOnce`: grep the engine for `cut`, `blocked`, `bound`, `refused`,
  `resume-at`, `verdict:` and assert each spelling is in the core.
- [ ] 4.2 Shell case `core#theRenderedFormsAreNamed`: the two rendered forms the case allows, each with the reason it
  is a rendering rather than a spelling; any other occurrence fails.
- [ ] 4.3 Retire the `jq` expressions the three verbs replace; record the count per engine file in the evidence.

## 5. Documents and evidence

- [ ] 5.1 `guidelines/Backlog.md` §7 states that the core owns the bounds, the spend and the budget.
- [ ] 5.2 `guidelines/Design.md` §12's worked example gains its second half (three verbs, one boundary).
- [ ] 5.3 `guidelines/Build.md` §10k's recipe reads the spend verb rather than re-summing a transcript.
- [ ] 5.4 Record in the evidence: the `jq` sites retired, the compile time (warm), and the XML tally of the stop
  cases before and after (they must be identical).

## 6. Verification

- [ ] 6.1 Full suite green, with its case count (both sources), wall time and compile line recorded.
- [ ] 6.2 Revert-check for the bound fallback: make the resolver stop at the role key and
  `core#theBoundResolutionIsOneAnswer` must fail; restore, forced green.
- [ ] 6.3 Revert-check for the rotation note: drop the `rotation` field and `core#aRotatedStreamIsALowerBound` must
  fail; restore, forced green.
- [ ] 6.4 Revert-check for the budget's hold path: make `next` return 1 instead of 6 and
  `core#theExitCodesAreUnchangedByTheseVerbs` must fail; restore, forced green.
- [ ] 6.5 Revert-check for the vocabulary rule: spell `blocked` in a script and `core#theVocabularyIsSpelledOnce` must
  fail; restore, forced green.
- [ ] 6.6 File every unrelated defect this work finds with `.pi/skills/create-issue`.
