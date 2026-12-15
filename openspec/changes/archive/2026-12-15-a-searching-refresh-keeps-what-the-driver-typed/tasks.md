# Tasks

The design's first Open Question (which mechanism the driver met) is answered by group 1 **before**
any code: the change is written for M1/M2 and stops if the log names M3 or M4. The second Open
Question (does the in-flight template keep `setLoading(true)`) decides one line inside 3.2 and
nothing in the task list.

## 1. Measure first (no code)

- [x] 1.1 Capture the car search log while typing two characters, on the owner's phone in an Android
  Auto projection session. Done 2026-12-14: the `adb logcat` ring buffer on the phone (a device-side
  `logcat -f` recorder did not survive the adb disconnect, so dump the buffer promptly after the
  reproduction). Verify: the capture contains the first search's
  `D/SearchScreen: Search results: N for '…'` line and states whether any `TEMPLATE` "template build
  failed" line or `FATAL EXCEPTION` appears.
- [x] 1.2 Read the capture into the mechanism table of `design.md` (M1/M2 vs M3 vs M4) and record the
  answer under its Open Questions. Done: M4 excluded (DropBox holds no crash, native crash, ANR or
  tombstone for the app), M3 absent (no `TEMPLATE` line), M1/M2 confirmed by ordering — the head
  unit's keyboard display is released 52 ms after the template carrying `setLoading(true)` and no
  list, and `CAR.IME` later reports the input lifecycle out of step. Recorded under "Measured on the
  car" in `design.md`. Verify: `design.md` names the mechanism, and says whether the `Searching`
  template keeps `setLoading(true)` or relies on rows alone — it drops the flag.
- [x] 1.3 Branch on 1.2's answer. Under M1/M2 continue with group 2. Under M3 or M4 stop here: file
  the finding as a tracker item naming the log line, and leave this change unapplied. Done: the answer
  is M1/M2, so the change continues; M3 (the `rowTitle` empty-title throw) is left to its own item as
  `design.md` D3 records. Verify: either the decision is written in `design.md` (M1/M2), or a tracker
  id is recorded in the change's proposal for a mechanism this change does not fix.

## 2. The two cases, red on HEAD

- [x] 2.1 Add `SearchScreenTest.searchingTemplateCarriesTheQueryTheDriverTyped`: start the screen,
  let the host report a two-character query, pump to the `Searching` state, and assert the served
  template's `initialSearchText` is that query. Verify: the case fails on HEAD (the assertion reads
  `null`, because `SearchScreen.kt:177-179` sets the text only for a pushed history screen) and the
  failure message names the carried text — record the red run.
  Done 2026-12-15: red on HEAD in
  `evidence/TEST-SearchScreenTest-red.xml` (`tests=20 failures=2`,
  `2026-12-15T00:23:42.339Z`), the message
  `the in-flight template must carry the text the driver typed expected:<[do]> but was:<[null]>`.
  The case reads the template from inside the in-flight request, which is the moment the host reads
  it: the gate publishes `Searching` before the provider is called, so the read is deterministic
  where the car's timing is not.
- [x] 2.2 Add `SearchScreenTest.searchingTemplateCarriesARow`: same setup, assert the served template
  carries an item list with at least one row while the search is in flight. Verify: the case fails on
  HEAD (`SearchScreen.kt:184-185` sets `setLoading(true)` and no list) and the failure message names
  the missing row — record the red run.
  Done 2026-12-15, same red XML: `the in-flight template must carry at least one row, not the
  search field alone`.

## 3. The screen change

- [x] 3.1 Remember the text the host last reported (`SearchScreen.kt:370`) and serve it as the
  template's search text in every build, not only for a pushed history screen
  (`SearchScreen.kt:177-179`). Verify: 2.1 is green and the history-screen case
  (`historyTapPushesScreenWithQuery`) still passes.
  Done: `SearchScreen.typedQuery` (`String?`, null until the host reports) set in
  `onSearchTextChanged` and read in `buildTemplate`; green run
  `evidence/TEST-SearchScreenTest-green.xml` (`tests=20 failures=0`,
  `2026-12-15T00:24:12.960Z`), `historyTapPushesScreenWithQuery` among the 20.
- [x] 3.2 Keep a list in the in-flight template (`SearchScreen.kt:184-185`): serve the suggestions on
  the session's first search and the previous results afterwards, and **drop `setLoading(true)`** as
  1.2 recorded. Verify: 2.2 is green, `emptyQueryShowsModeRowsAndHistory` and
  `typingReplacesSuggestionsWithResults` still pass, and the served template under a search in flight
  carries a row and does not set the loading flag.
  Done: the `Searching` branch serves `buildResultsList()` / `buildSuggestionsList()` /
  `buildNoResultsList()` by what the screen already had, and no loading flag; the same green XML
  carries all three cases.
- [x] 3.3 State the rule in `guidelines/UICar.md` §6b: a template served while the car search's
  request is in flight carries the typed query and a row, and why (a field-restoring host must get
  what the driver typed back). Verify: the rule cites the spec scenarios and the two case names, and
  the section's byte figure in `AGENTS.md`'s routing table is re-measured and updated if it moved.
  Done: the rule is the last bullet of §6b and cites both scenarios and both case names; §6b measured
  7.4 kB (`§6b 7.4 kB (measured 2026-12-15)` in `AGENTS.md`), from 6.1 kB.
- [x] 3.4 Reach the new §6b rule from `tools/doc-routes.json`: a named rule its map never gains is a
  red step (`tools/check-rule-routes.sh`, and the `everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState`
  case of its selftest), so the rule is listed in both route blocks that carry its §6b siblings.
  Verify: `tools/check-rule-routes.sh` reports "all 688 named rule(s) are reached" (exit 0) and
  `tools/tests/check-rule-routes-selftest.sh` passes all 14 cases.
  Done 2026-12-15: one line added beside each `the car search has the same request lifecycle as the
  phone.` entry; both steps green under the gate.

## 4. Falsification and gate

- [x] 4.1 Revert-check the carry: remove the carried text from `buildTemplate` only, and confirm
  2.1 reddens for that reason, then restore and confirm green (`revert-check` skill). Verify: both
  runs recorded, the restored tree byte-identical to the pre-mutation one.
  Done 2026-12-15: `evidence/mutation1.log` — the query case alone failed
  (`2 tests completed, 1 failed`) with the carried text removed; the file restored
  `sha256 d17d5d0cf32039f0cb4e261cc4b24eed2b51c45ae7602b7eca4aa6af9d7582ba` (`sha256sum -c` OK).
- [x] 4.2 Revert-check the row: restore the bare `setLoading(true)` branch only, and confirm 2.2
  reddens, then restore. Verify: both runs recorded.
  Done 2026-12-15: `evidence/TEST-SearchScreenTest-mutation2-row.xml`
  (`tests=2 failures=1`) and `evidence/mutation2.log` — the row case alone failed with
  `setLoading(true)` restored; the file restored to the same sha256.
- [x] 4.3 Run the focused suite `:auto:testDebugUnitTest --tests "*SearchScreenTest*"` and then the
  compiled gate for the delta (`Build.md` §2 scope block), naming any exclusion. Verify: the run's
  verdict per `BuildEvidence.md` §4a, with the two new cases in the XML tally.
  Done: `:auto:testDebugUnitTest` is the module's only unit-test task
  (`./gradlew :auto:tasks --all`; `:auto` has no flavors, so the `testAutomotiveDebugUnitTest` this
  task first named does not exist). The focused suite is green (20 cases) and the gate is the run's
  `LOOP-GATE:` line, run once by `tools/loop/gate.sh`.

## 5. The car check

- [ ] 5.1 On the owner's car, in an Android Auto projection session, type a four-letter query one
  character at a time with a pause long enough for each search to run: every character lands, the
  rows refine with each one, and the field keeps what was typed. Verify: one logcat capture with the
  `Search results: N for '…'` line for each prefix (not only the last character), plus a screenshot
  of the field holding the full query (`device-check` skill).
  Owed to the owner: the projection session needs the owner's car and head unit, so this run leaves
  it open. The host evidence above is the red-then-green pair on the two template properties this
  capture is the only way to see.

## Workflow follow-up

- File the tracker item that closes the owner's report, once 5.1's evidence exists, through
  `tools/issues/create.sh` (skill `create-issue`), and name the tracker id in the archive's
  evidence.
- Archive the change only after 4.3 is green and 5.1's capture is attached.
- If 1.3 stopped the change: file the M3 or M4 finding as its own item instead, and note in this
  change's proposal why it was not applied.
