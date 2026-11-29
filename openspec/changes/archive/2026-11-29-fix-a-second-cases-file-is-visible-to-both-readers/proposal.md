# Fix: a second cases file is visible to both start-up readers

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

The suite's two start-up readers took one hard-wired cases path, so a cases file the profile would name a second time
was invisible before any body moved. Measured against the tree at `26062427796e33056727a374e77c8d3ab73d7f15`:

- `tools/loop/tests/loop-selftest.sh:537` handed the row/body/arm comparison exactly one path
  (`case_scan_files=("$root/tools/loop/tests/loop-cases.sh")`, plus the arm table's own file when the tree carries
  one), so the rows and bodies of a second file were outside the comparison.
- `tools/loop/tests/loop-selftest.sh:624` handed the `# files:` declaration reader the same one path
  (`awk … "$root/tools/loop/tests/loop-cases.sh"`), so every case a second file holds answered `<undeclared>`
  (`:722`) and a `--files` selection over it named nothing.
- The sourcing itself was one `source` of one path (`:498-501`), and `tools/loop/loop.conf` named no set at all: there
  was no key whose value could be read.

Root cause, one sentence: the suite's cases files were a literal path inside the script, so the profile had no value
that could name a second file and neither reader could be handed one.

The red case, with the production change reverted to the one hard-wired path —
`driver#aSecondCasesFileIsVisibleToBothStartUpReaders` fails because the second file's row is held to a body the scan
never read (`evidence/red-on-base.log`, `evidence/red-on-base.xml`, 2026-11-29T09:08:46Z):

```
$ tools/loop/tests/loop-selftest.sh --case driver#aSecondCasesFileIsVisibleToBothStartUpReaders
driver#aSecond…|  a profile naming two cases files is accepted: loop-selftest: stub#two is a dispatch arm whose body case_stub_two is not in the cases files the suite reads (issue #929)
FAIL driver#aSecondCasesFileIsVisibleToBothStartUpReaders
```

## What changes

1. **The profile names the set.** `tools/loop/loop.conf` gains `LOOP_CASE_FILES`, space-separated and
   repository-relative, empty meaning the one file the suite has today — the shape `LOOP_SELFTEST_JOBS` and
   `LOOP_TMP_DIR` already use for their defaults.
2. **The suite sources the set in the order the value names it**, reading each file's own `loop_shell_cases` right
   after its own source, and keeps the resulting paths in `case_paths` (`loop-selftest.sh:504-520`). The declared rows
   are the union, in that order.
3. **The comparison is handed the set** (`case_scan_files=("${case_paths[@]}")`, `:539`) and its bodies and arms are
   those of every file read; the "a cases file that defines no body at all dispatches by convention" rule and the
   `stub#owns`/heredoc exemptions are the ones it already carried. Two messages name the file a stray body came from
   by its own name instead of the literal `loop-cases.sh`.
4. **The declaration reader is handed the set** (`:614`), keyed by the case name it reads from each file in that
   order, so the map's value for a case is the `# files:` line of the body's own file.
5. **The mutation set follows**: record `1122.1` puts the comparison back on the one hard-wired path and names the new
   case, and record `48.1`, which anchored on the `source` line this change replaced, anchors on the one source in the
   set's loop (`tools/loop/tests/loop-mutations.sh`).

## Bound

The hunk→case map is not touched: `case_file` (`:661`), `case_spans` (`:664`) and the `git diff -U0 … -- "$case_file"`
narrowing stay exactly as they are, and are the sibling item's. No case body moves, no row, arm or `# files:` line is
added or removed, and `--case`, `--group`, `--files` and `--from-git` read as they did for the one file the suite has
today — the guard is byte-identical output for `--list` and `--case-files`.
