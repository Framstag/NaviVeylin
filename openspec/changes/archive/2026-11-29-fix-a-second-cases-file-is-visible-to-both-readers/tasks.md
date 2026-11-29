# Tasks — #1122, a second cases file is visible to both start-up readers

## 1. The profile names the set (`tools/loop/loop.conf`)

- [x] 1.1 `LOOP_CASE_FILES` is documented and set to empty, which is the one file the suite has today
      (`tools/loop/tests/loop-cases.sh`); space-separated, repository-relative, read once. Verification: the new case
      runs a profile that appends `LOOP_CASE_FILES` to a copy of the profile, and a copy that does not, and asserts
      `--list` and `--case-files` print the same bytes for both (`tools/loop/loop.conf:441-448`).

## 2. The suite sources the set (`tools/loop/tests/loop-selftest.sh`)

- [x] 2.1 each named file is sourced in the order the value names it, its own `loop_shell_cases` read immediately after
      its own source, and the resulting paths kept in `case_paths` (`:504-520`). Verification: the new case's second
      file's row `stub#two` is listed by `--list`, which is only possible if the second file was sourced.
- [x] 2.2 the row/body/arm comparison is handed `"${case_paths[@]}"` instead of one path (`:539`), and the two messages
      that named the literal `loop-cases.sh` name the file the stray body was read from. Verification: the new case
      asserts no `no row in LOOP_SHELL_CASES` line and no `is not in the cases files the suite reads` line;
      `driver#aCaseWithNoSelectionRowIsRefused` and `driver#anArmTableInASecondFileIsCompared` still hold the two
      refusals the union must keep.
- [x] 2.3 the `# files:` declaration reader is handed the set (`:614-626`), one read per file in the profile's order,
      keyed by the case name. Verification: the new case asserts `--case-files` prints
      `stub#two<TAB>tools/loop/run.sh` and no `<undeclared>`.

## 3. The guard the item names

- [x] 3.1 `driver#aSecondCasesFileIsVisibleToBothStartUpReaders` is written, listed in `LOOP_SHELL_CASES` and
      dispatched in `loop_run_shell_case`, its first-line `# files:` naming the cases files and `tools/loop/`. The
      nested fixture names two files, the second holding a row and a body and no arm, and the case asks `--list`,
      `--case-files` and the byte-identity of both against a profile that names nothing. Verification:
      `tools/loop/tests/loop-selftest.sh --group driver` — 49 of 49 pass.
- [x] 3.2 the red half: with the comparison put back on the one hard-wired path, the case fails on the reason the item
      gives (`evidence/red-on-base.log`), and it passes with the change (`evidence/green-on-change.log`).
- [x] 3.3 `driver#everyCaseDeclaresTheFilesItCanReach` and `driver#aCaseWithNoSelectionRowIsRefused` stay green, and
      `--list`/`--case-files` over the one-file tree are byte-identical to the same run with no key set, which the new
      case's third block diffs. Verification: the same `--group driver` run.
- [x] 3.4 the mutation set names the new invariant: record `1122.1` puts `case_scan_files` back on the one hard-wired
      path and names `driver#aSecondCasesFileIsVisibleToBothStartUpReaders` as the case that must fail, and record
      `48.1` no longer anchors on the `source` line this change replaced — it anchors on the one source in the set's
      loop. Verification: `bash tools/loop/tests/loop-mutations.sh --check` — 474 of 474 records apply, and the case's
      red half above is that same mutation run by hand (`evidence/red-on-base.log`).

## 4. Not this change

- [x] 4.1 the hunk→case map (`case_file` `:661`, `case_spans` `:664`, the `--from-git` narrowing) is the sibling item's
      and is untouched; `LOOP_CASE_FILES` names the set the two start-up readers take and nothing else.
