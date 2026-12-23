# Tasks — the typed protocol core

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate for every task:
`bash tools/loop/tests/loop-selftest.sh --files tools/loop/…` while iterating, one full run before the change is
complete. No Gradle build is owed: no compiled *app* file changes, and the core is compiled by the engine's own
`loop_core` (`guidelines/Build.md` §2, the scope block). Depends on `run-event-stream-is-typed` (the `spend` verb
reads that record) and should land after `run-sh-is-split-along-the-stream` (the core enters that layout table's
bound).

## 1. The core's skeleton and its compile path

- [ ] 1.1 `tools/loop/core/Json.java` — copied by value from `tools/issues/core/Json.java`, with its header
  saying it is a copy on purpose (`PORTING.md`) and that the two cores share no dependency. Verify: it compiles
  alone (`javac --release 17 -d /tmp/x tools/loop/core/Json.java`).
- [ ] 1.2 `tools/loop/core/LoopCore.java` — the verb dispatch: `state`, `verdict`, `bounds`, `spend`, `budget`;
  an unknown verb exits 3 naming it, and no verb prints anything but one document on stdout. Verify: case 1.5.
  Satisfies `A verb answers one JSON document`.
- [ ] 1.3 `lib.sh` gains `loop_core`: resolve the core directory, digest its sources (`sha256sum` of the sorted
  files, `cksum` fallback as the issue tooling uses), compile into a staging directory named by the digest when
  absent, refuse once with exit 1 and a line naming JDK 17 when no compiler answers. Verify: case 1.6.
  Satisfies `The core is compiled once per source digest`.
- [ ] 1.4 `tools/loop/tests/loop-selftest.sh` gains `core_ensure` for the loop's core, at the first selected case
  that asks — the same shape the driver already has for the issue tooling's core. Verify: the suite's summary
  names one compile.
- [ ] 1.5 Cases `core#theAnswerIsOneJsonDocument`, `core#aMalformedInputIsARefusal`,
  `core#noPartialParseOnFailure`: drive the verb dispatch with a fixture document that is fine, one that is not
  JSON, and one that fails after a valid field. Each declares `# files: tools/loop/core/ tools/loop/lib.sh`.
- [ ] 1.6 Cases `core#theDigestIsTheCompileKey`, `core#oneCompilePerDigest`, `core#aMissingCompilerIsOneRefusal`:
  compile, call twice, and count the compile lines; then run with `javac` shadowed by a probe that records its
  argv and refuses.

## 2. `state` — the run's document

- [ ] 2.1 `State.java`: the declared fields, the accessors, the writer that refuses an undeclared field, and the
  batch count query (`state counts`) answering the six counts `report.sh` derives today. Verify: cases 2.3 and 2.4.
  Satisfies `The loop's protocol values ... by one core`.
- [ ] 2.2 `report.sh`'s count queries (`:84`–`:91`) move to `state counts`, one invocation; the printed report is
  byte-identical on a fixture state. Verify: `report#…` cases unchanged and green.
- [ ] 2.3 Cases `core#theStateIsWrittenByTheCore` and `core#theStateAReadCannotParseIsRefused`: write an item
  through the core and read the counts back; then hand it a state with an undeclared field.
- [ ] 2.4 Case `core#theVocabularyIsSpelledOnce`: grep the engine for the protocol's words (`cut`, `blocked`,
  `bound`, `refused`, `resume-at`, `verdict:`) and assert each spelling lives in the core.

## 3. `verdict` — the child's answer

- [ ] 3.1 `Verdict.java`: one answer in, one object out — `closed`, `blocked`, `refused`, `skipped`, or
  `unsupported-shape` with the bytes read and the reason. Verify: case 3.2, and a fixture carrying the 0-byte
  answer #882 cost 14.5 Mtok for.
- [ ] 3.2 Cases `core#aVerdictIsOneObjectNotProse`: a report with a verdict line, one without, one that is empty,
  one whose verdict word is unknown. Each answers one object and never a guess.
- [ ] 3.3 `run.sh`'s `report_verdict`, `last_line`, `answer_complete`, `gate_answered`, `change_answered` call the
  verb; the printed lines and the retry classes are unchanged (`fix: the answer-empty retry` #882's behaviour is
  preserved, not re-decided).

## 4. `bounds`, `spend`, `budget`

- [ ] 4.1 `Bounds.java` + `run.sh`'s `child_cap`, `child_turn_bound`, `child_context_bound`,
  `child_checks_bound`, `child_agent_cmd_key`: one verb answers (role, item class) → key, value, fired. Verify:
  the existing `run#…` bound cases are green with no case body changed.
- [ ] 4.2 `Spend.java`: the event stream in, the numbers out (turns, tokens, context worst case, tool calls, per
  role and per phase, and the share after an item's first gate). Verify: `report.sh`'s spend lines are
  byte-identical on a fixture stream.
- [ ] 4.3 `Budget.java`: the arithmetic behind `state.sh next`, answering one decision object; `next` keeps its
  text and its exit codes 0/3/6. Verify: `state#nextHonoursEveryStopCondition` and the hold cases are green.
- [ ] 4.4 Retire the `jq` expressions the five verbs replace and record the before/after count
  (`grep -c 'jq '` per engine file) in the change's evidence.

## 5. The boundary's own guarantees

- [ ] 5.1 Cases `core#theExitCodesAreUnchanged`, `core#oneCallPerPhase`, `core#noCaseNeedsANewBoundary`: drive a
  run with the core behind every script, assert every exit code, count the core's invocations per phase from the
  run's record, and assert no case body changed for the core.
- [ ] 5.2 Cases `core#thePortabilityCheckReadsTheCore`, `core#theCoresCasesDeclareTheCore`:
  `bash tools/check-portability.sh --quiet` must see the core, and each `core#` case must declare it.
- [ ] 5.3 `tools/loop/loop.conf` records nothing new on purpose — state that in the change's report; the core's
  cache directory is resolved by the engine, not by the profile.

## 6. Documents

- [ ] 6.1 `guidelines/Backlog.md` §7 names the core as the protocol's one owner. Verify
  `bash tools/check-doc-routes.sh`.
- [ ] 6.2 `guidelines/Design.md` §12 gains the rule that an engine's protocol is one typed value, with the loop's
  core as the worked example. Verify the section's route row still resolves.
- [ ] 6.3 `PORTING.md` "What to copy" gains `tools/loop/core/`; "Prerequisites" keeps its JDK row and states that
  two cores now need it. Verify `bash tools/check-portability.sh --quiet` and the portability self-test.

## 7. Verification

- [ ] 7.1 Full suite green, with its case count and wall time recorded.
- [ ] 7.2 Revert-check for the partial-parse refusal: make `State` return what it parsed before the failure and
  `core#noPartialParseOnFailure` must fail; restore, forced green.
- [ ] 7.3 Revert-check for the digest cache: drop the digest from the cache key and
  `core#theDigestIsTheCompileKey` must fail; restore, forced green.
- [ ] 7.4 Revert-check for the unchanged exit codes: make `state.sh next` return 1 instead of 6 on a hold and
  `core#theExitCodesAreUnchanged` must fail; restore, forced green.
- [ ] 7.5 Revert-check for the verdict's no-guess rule: make `Verdict` answer `blocked` for an empty answer and
  `core#aVerdictIsOneObjectNotProse` must fail; restore, forced green.
- [ ] 7.6 Record the measured costs in the change's evidence: cold and warm compile time, the core's invocation
  count for one item from that item's record, and the `jq` sites before/after.
- [ ] 7.7 File every unrelated defect this work finds with `.pi/skills/create-issue`.
  core as the worked example.
  (a pure function → the core's `Cases`, a process fact → a shell case) and names the JVM-start cost that decides
  it. Verify `bash tools/check-doc-routes.sh`.
- [ ] 6.4 `PORTING.md` "What to copy" gains `tools/loop/core/`; "Prerequisites" keeps its JDK row and states that two
  cores now need it. Verify `bash tools/check-portability.sh --quiet` and the portability self-test.

## 7. Verification

  line recorded.
  **Java** case `core#noPartialParseOnFailure` must fail; restore, forced green.
  and `core#theCoreListsItsOwnCases` must fail; restore, forced green.
  one item from that item's record; the `jq` sites before/after; and the harness claim — the same 100 fixtures
  through the binary (shell, 100 JVM starts) against one `Cases` invocation (Java).
- [ ] 7.8 File every unrelated defect this work finds with `.pi/skills/create-issue`.
