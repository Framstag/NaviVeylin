# Tasks — the cases move is a stream, not a reading

## 1. The stream

- [x] 1.1 `tools/loop/tests/split-cases.sh <group> …` / `--all-but <group> …` / `--dry-run` / `--list` /
      `--case-files`, one `awk` pass that writes each selected block to `tools/loop/tests/cases/<group>.sh` and the
      rest to the remainder, and the remainder replaces the cases file. Verification:
      `driver#theCasesMoveWithoutARead` — the moved bodies are gone from the cases file.
- [x] 1.2 the moved rows leave `LOOP_SHELL_CASES` in `tools/loop/tests/loop-case-index.sh` while their dispatch arms
      stay, and the new files are appended to `LOOP_CASE_FILES` after the cases file. Verification: the same case —
      `--case-files` names `loop-cases.sh tools/loop/tests/cases/alpha.sh` and `--list` names the same file for each id.
- [x] 1.3 the assertion: the id set across every file the profile names is the same before and after, no id answers
      from more than one file, and each moved id answers from the file it was moved to; a failure restores the three
      files and exits non-zero. Verification: the same case compares `ids_before` with `ids_after` for six ids.
- [x] 1.4 a group already moved is filtered out, so a second run prints `nothing to do` and writes nothing; a group
      the tree does not declare is refused with exit 2. Verification: the same case's `md5sum` comparison over the
      four files and its `nosuchgroup` refusal.

## 2. The row that bounds it

- [x] 2.1 `tools/loop/layout.tsv` carries the row for `tests/split-cases.sh` — 282 lines plus the quarter.
      Verification: `driver#noEngineFileExceedsItsBound`.

## 3. The case and its registration

- [x] 3.1 `driver#theCasesMoveWithoutARead` in `tools/loop/tests/loop-cases.sh`, first line `# files:` naming the
      tool, the cases file, the index and the profile; it runs the tool on a fixture of three groups, so the real
      cases file is never read. Verification: `driver#everyCaseDeclaresTheFilesItCanReach`.
- [x] 3.2 the case's row in `LOOP_SHELL_CASES` and its dispatch arm in `tools/loop/tests/loop-case-index.sh`.
      Verification: `bash tools/loop/tests/loop-selftest.sh --case driver#theCasesMoveWithoutARead`.

## 4. The red case

- [x] 4.1 the case fails on the base tree because the tool is absent (`evidence/red-on-base.log`,
      `evidence/red-on-base.xml`), and passes on the change (`evidence/green-on-change.log`,
      `evidence/green-on-change.xml`).
