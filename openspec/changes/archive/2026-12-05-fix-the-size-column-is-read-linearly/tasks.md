# Tasks — the size column is read in linear time

- LOOP-ROUTE: guidelines/BuildEvidence.md §7

## 1. The case, red

- [x] 1.1 `osmscout-client-java/src/test/java/com/framstag/libosmscout/client/BasemapManagerTest.java`:
      `testTableListingSizeCellWithoutUnitIsReadLinearly` — a table row whose size cell is 80 000 digits and names no
      unit parses in under 2 s and reports size `0`.
- [x] 1.2 It runs on the base commit and fails for the finding's reason — the wall clock, not the parsed size:
      `tests=28 failures=1`, `2026-12-05T04:24:57.653Z`, "an 80 000-digit size cell that names no unit took 72419 ms
      to parse" (`evidence/red-on-base.xml`, `evidence/red-on-base.log`).
- [x] 1.3 The case for the pre-formatted site was written, ran on the base and on the change, and failed both times on
      an assertion about the archive count rather than the clock: `parsePreformattedListing`'s quote scan
      (`BasemapManager.java:339`, `:341`) yields no href for a real pre-formatted line, so the size column is never
      read there. It was removed — a case that fails for another defect asserts nothing about this one — and
      `design.md` carries that measurement instead.

## 2. The fix

- [x] 2.1 `BasemapManager.parseSizeBytes(String)` (`BasemapManager.java:381`) — one forward scan, ASCII whitespace and
      ASCII digits as `\s` and `\d` read them, `0` for a column that names no unit or does not parse.
- [x] 2.2 The two `Pattern.compile("([\\d.]+)\\s*([KMG])")` sites (`:301`, `:362`) call it, and neither compiles an
      expression for the size column any more.
- [x] 2.3 The listing behaviour is unchanged: `testParseDirectoryListingSizes` (`769K`, ` 39M`, `2.4M`),
      `testParseDirectoryListingNames`, `testParseDirectoryListingDates` and `testArchiveSizeHuman` stay green without
      being edited.

## 3. Verification

- [x] 3.1 Revert-check: with the production change removed again the same case fails on the same reading (72419 ms,
      `evidence/red-on-base.xml`), and with it restored the suite is green: `tests=28 failures=0`,
      `2026-12-05T04:26:18.183Z`, suite time 0.231 s (`evidence/green-on-change.xml`, `evidence/green-on-change.log`).
- [x] 3.2 `tools/look.sh '\[\\d\.\]\+' --path osmscout-client-java/src/main/java` names no site of the reported
      expression, and `tools/look.sh 'parseSizeBytes'` names the one scan and its two callers.
- [x] 3.3 `./tools/loop/gate.sh` green, its tally quoted in the worker's report block.
- [ ] 3.4 SonarQube Cloud reports no `java:S8786` finding for this file on the next analysis of `main` — the re-report
      is the scan's, so this task is the item's closure condition, not a step of this change.
