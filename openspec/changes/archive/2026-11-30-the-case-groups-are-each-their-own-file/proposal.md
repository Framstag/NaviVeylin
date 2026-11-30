# Improvement: every group of the suite's cases is a cases file of its own

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

Item #1130. The two plural readers landed (`#1122`, `#1123`, `#1108`), so a cases file named by the profile is
sourced, listed and compared with every other — and the suite itself stayed one file. Measured on the base commit
`c79c3b061d1a2114068a276d433fbb3cb5f2da43`:

- `tools/loop/tests/loop-cases.sh` was 25 344 lines and 1 728 633 bytes, and it held every group's bodies: the
  declared set at `tools/loop/tests/loop-case-index.sh:9` and the arm table at
  `tools/loop/tests/loop-case-index.sh:1187` had moved out (issue #1108), but the 21 groups beside `run#`/`report#`
  sat in the same file the index's arms dispatched into.
- `tools/loop/loop.conf:451` named no cases file at all (`LOOP_CASE_FILES=""`), so the profile could not say that a
  group answers from its own file even where one existed.
- The read a case-adding change owes the suite — the suite's own rule, and the complaint epic #895 is named for — was
  therefore the whole cases file: 25 344 lines to add one body, and every delta to one group paid for the 21 others.

Root cause, one sentence: the suite's case bodies had no file per group, so the one path that held them all was also
the only path a case-adding change could read.

The red case, with one group's bodies put back in the glue file (the move reverted for `census#`) —
`driver#everyGroupIsItsOwnCasesFile` fails because the group's own file holds no body while the arm table still hands
it eight rows (`evidence/red-on-base.log`, `evidence/red-on-base.xml`, 2026-11-29T23:27:04Z):

```
$ tools/loop/tests/loop-selftest.sh --case driver#everyGroupIsItsOwnCasesFile
--- driver#everyGroupIsItsOwnCasesFile[0] (exit 1)
  census# answers one body in census.sh per row the index hands it (arm table 8, bodies 0) — a group is whole in its file or it is not moved: expected '8', got '0'
FAIL driver#everyGroupIsItsOwnCasesFile
```

## What changes

1. **One file per group.** The bodies of `state#`, `prescreen#`, `worktree#`, `evidence#`, `check#`, `labels#`,
   `prompt#`, `gate#`, `measure#`, `usage#`, `adapter#`, `trim#`, `clean#`, `mutation#`, `driver#`, `look#`, `policy#`,
   `phase#`, `repeat#`, `census#` and `core#` move into `tools/loop/tests/cases/<group>.sh`, byte for byte, and each
   file answers no row of its own (`loop_shell_cases() { :; }`, `tools/loop/tests/cases/census.sh:7`): the declared set
   and the dispatch table stay in the index (`tools/loop/tests/loop-case-index.sh:9`,
   `tools/loop/tests/loop-case-index.sh:1187`), so the suite's order is the index's whatever order the profile names
   the files in.
2. **The profile names them.** `tools/loop/loop.conf:451` sets `LOOP_CASE_FILES` to the glue file and the 21 group
   files, and the key's own comment states what a split file is (`tools/loop/loop.conf:443`).
3. **The gate owes the suite for a cases file.** `tools/loop/loop.conf:1087` gains the two rows that make a delta to
   `tools/loop/tests/cases/*` owe the suite's own step and the mutation set's check — the profile's rule that every
   path a step's tools read is a glob that owes that step's command set.
4. **The glue file keeps what is not a group.** `tools/loop/tests/loop-cases.sh` is 13 251 lines: the glue (it sources
   the index at `tools/loop/tests/loop-cases.sh:36`, declares the helper map, the core's token set at
   `tools/loop/tests/loop-cases.sh:52`) and the `run#`/`report#` bodies, which are the sibling item's; the ten
   `case_stub_*` bodies in it are the nested stand-in suite a `run#` case writes into a throwaway tree, not a declared
   group — the index hands `stub#` no row at all.
5. **The records follow the bodies.** The three mutation records that quoted a line of the old cases file now name the
   file the body lives in (`tools/loop/tests/loop-mutations.sh:387`, `tools/loop/tests/loop-mutations.sh:520`,
   `tools/loop/tests/loop-mutations.sh:533`).
6. **The guard the item names.** `driver#everyGroupIsItsOwnCasesFile` (`tools/loop/tests/cases/driver.sh:1692`) holds
   the move: per group, its file exists, the profile names it, the file answers one body per row the index hands the
   group, and no body of it is left at the glue file's top level; and every file in the cases directory is named by
   the profile, so a file nothing sources is red rather than dead.

## What it does not claim

The `run#`/`report#` groups (252 bodies) stay in the glue file: they are the sibling item's, and this
change does not touch them. Nothing is chunked further (issue #1106), and no case id, arm, order or `# files:`
declaration changes: the suite lists 593 ids where the base listed 592, and the added id is this change's guard
(`evidence/list-diff.log`).

## Verification

- `driver#everyGroupIsItsOwnCasesFile`, `driver#everyCaseDeclaresTheFilesItCanReach`, `state#initAndShowRoundTrips`,
  `driver#theCaseIndexIsItsOwnFile` and `driver#aSecondCasesFileIsVisibleToBothStartUpReaders` are green on the change
  (`evidence/green-on-change.log`, `evidence/green-on-change.xml`: 5 cases, 0 failures).
- `bash tools/loop/tests/loop-mutations.sh --check` reports all 477 records applying to the file each names
  (`evidence/mutations-check.log`).
- The read a case-adding change owes the glue file falls from 25 344 lines / 1 728 633 bytes to 13 251 lines /
  900 946 bytes, plus its own group's file (`evidence/read-cost.log`).
