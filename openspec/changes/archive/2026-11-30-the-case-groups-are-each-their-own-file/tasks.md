# Tasks — #1130, every group of the suite's cases is a cases file of its own

## 1. The bodies move, one file per group (`tools/loop/tests/cases/`)

- [x] 1.1 the bodies of the 21 groups beside `run#`/`report#` are cut out of `tools/loop/tests/loop-cases.sh` into
      `tools/loop/tests/cases/<group>.sh`, byte for byte, each file carrying the suite's own header comment, its
      `# files:` lines and a `loop_shell_cases() { :; }` that answers no row
      (`tools/loop/tests/cases/census.sh:7`). Verification: `driver#everyGroupIsItsOwnCasesFile` asserts, per group,
      that its file holds one body per row the index hands the group and that no body of the group is left at the glue
      file's top level; the suite still lists 593 ids where the base listed 592 (`evidence/list-diff.log`).
- [x] 1.2 the glue file keeps the glue: it sources the index (`tools/loop/tests/loop-cases.sh:36`), declares the helper
      map and the core's token set (`tools/loop/tests/loop-cases.sh:52`), and holds the `run#`/`report#` bodies the
      sibling item owns. Verification: `driver#everyCaseDeclaresTheFilesItCanReach` is green over the new set, and
      `driver#theCaseIndexIsItsOwnFile` still holds that neither the declared set nor the arm table is at the glue
      file's top level.
- [x] 1.3 the declared set and the dispatch table are untouched apart from one added row and one added arm
      (`tools/loop/tests/loop-case-index.sh:1187`), so every id, arm, order and `# files:` declaration is the base's.
      Verification: `evidence/list-diff.log` shows exactly `+driver#everyGroupIsItsOwnCasesFile` against the base's
      list, and `state#initAndShowRoundTrips` is still the set's first row and still runs green.

## 2. The profile names the files (`tools/loop/loop.conf`)

- [x] 2.1 `LOOP_CASE_FILES` names the glue file and the 21 group files (`tools/loop/loop.conf:451`), and the key's
      comment states what a split file is and where the declared set lives (`tools/loop/loop.conf:443`). Verification:
      `driver#everyGroupIsItsOwnCasesFile` reads the value and requires each group's path to be named in it, and
      requires every file in the cases directory to be named.
- [x] 2.2 the gate owes the suite for a cases file: a delta to `tools/loop/tests/cases/*` owes
      `loop-selftest.sh --from-git {base}` and `loop-mutations.sh --check` (`tools/loop/loop.conf:1087`).
      Verification: `gate#theMapCoversEveryPipelineStep` and `gate#aPathACheckReadsOwesThatStepsCommandSet` are green
      over the edited profile.

## 3. The records follow the bodies (`tools/loop/tests/loop-mutations.sh`)

- [x] 3.1 the three records that quoted a line of the old cases file name the group's file instead —
      `54.11` and `80.2` (`gate#theMapCoversEveryPipelineStep`, `tools/loop/tests/loop-mutations.sh:387`,
      `tools/loop/tests/loop-mutations.sh:533`) and `53.10` (the declaration mutation runs
      `driver#everyCaseDeclaresTheFilesItCanReach` against `gate#theDeltaSelectsTheSuitesItTouches`'s `# files:` line,
      `tools/loop/tests/loop-mutations.sh:520`). Verification: `loop-mutations.sh --check` reports all 477 records
      applying to the file each names (`evidence/mutations-check.log`).

## 4. The guard the item names

- [x] 4.1 `driver#everyGroupIsItsOwnCasesFile` (`tools/loop/tests/cases/driver.sh:1692`) is added to the declared set
      and the arm table, and holds the move: file per group, named by the profile, one body per row, nothing left in
      the glue, no unnamed file in the cases directory. Verification: green on the change
      (`evidence/green-on-change.log`) and red with one group's bodies reverted into the glue
      (`evidence/red-on-base.log`, `evidence/red-on-base.xml`).
- [x] 4.2 the guard is a case-adding change's own read: the glue file a case-adding change reads is 13 251 lines where
      the base's was 25 344, and its own group's file is the second read (`evidence/read-cost.log`).
