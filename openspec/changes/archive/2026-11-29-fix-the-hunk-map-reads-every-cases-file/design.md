# Design — #1123, the hunk→case map reads every cases file the delta names

## Root cause

`case_file` was a literal (`tools/loop/tests/loop-selftest.sh:665` before this change) and both halves of the map
read it: the spans (`case_spans < "$root/$case_file"`) and the delta's hunks (`git diff -U0 "$from_git" --
"$case_file"`). One file, so a hunk in a second cases file had no span table to be placed in; `narrow_cases` came
back empty, the leg was not narrowed, and a delta that lands in a moved body fell back to the whole set (or, with
`--files`, to "no case owns this path") instead of the case the hunk sits in.

## The single fix

The map is a function of two things per changed path: the spans of the cases file that path belongs to, and the hunks
the delta carries in that same file.

1. The set's repository-relative paths are kept beside the absolute ones (`case_rels`), so the narrowing can name the
   paths the delta and the profile agree on (`narrow_files`).
2. One hunk row per hunk of **each** such file, each row carrying its path (`printf "%s\t…", f`: the path is the
   first field). A file contributes nothing when the delta carries no hunk in it.
3. The spans are read per file, twice — the working tree's and the base's — behind `W`/`B` marker rows, so a hunk that
   adds a line is placed in the working tree's spans and a hunk that only deletes is placed in the base's.
4. A hunk is looked up in the spans of the file its own row names (`k = rev SUBSEP $1`), and in no other file's: this
   is what makes two files' line numbers two tables rather than one. The name stands only when the hunk's whole range
   sits inside one span of that file (`same`).
5. The union of the names is filtered by the declared rows; the leg narrows when it is non-empty. A hunk outside every
   body keeps the leg whole, as before — the cheap side to be wrong on.

## The defect the new case found, and its fix

The first run of `driver#aHunkInEachOfTwoCasesFilesSelectsBothCases` narrowed to `stub#one` only, with `narrow_files`
correctly naming two files — so the fault was upstream of the lookup. A command substitution drops its output's last
newline, so `hunks="$hunks$(…)"` in a loop glued one file's last row onto the next file's first row (`…13\t1tools/…`):
one row, one path, one case. The rows are now appended with their own newline and the stream is written with
`printf '%s'`. Measured by hand against the two-file fixture, with the block run standalone against the same
hunk rows: before the fix `narrow_cases=stub#one`; after it, both cases.

## Blast radius

- `tools/loop/tests/loop-selftest.sh`: the narrowing block only (`:665-745`), plus `case_rels` beside `case_paths`
  (`:504-509`). No other reader, no selection path (`--case`, `--group`, `--files`), and no case body moves.
- `tools/loop/tests/loop-cases.sh`: one case, its row and its dispatch arm.
- `tools/loop/tests/loop-mutations.sh`: one record (`1123.1`).
- A one-file tree: `narrow_files` holds the one file, the sentence is the old one (`the case file's hunks`), and the
  two cases that hold that shape stay green.

## Rollback

Revert the change directory's patch: `case_rels` and the per-file loop go, `case_file` and the single-file hunk list
come back, the one case and `1123.1` come out of the two files, and the suite reads as it did at
`dbe8cc1dd7d42f2ec86ac4c24c368595cb47b4e4`. No profile key, no record and no archived spec depends on the new shape;
`LOOP_CASE_FILES` is untouched.

## Alternatives the evidence eliminated

- **Keying the map by file name only** (`case_spans` per file, hunks taken from `git diff` over the whole delta): a
  hunk row would then carry no path, and two files with the same line numbers would place each other's hunks — the
  line number is only meaningful inside the file it counts in. Rejected; each row carries its path.
- **Narrowing per file and stopping at the first file with a hit** (the shape the one-file code had, run twice): a
  delta with one hunk in each of two files would owe one case and skip the other, which is the silent degradation the
  item names, moved one level down. Rejected; the leg is the union.
- **Reading the two files' spans as one concatenated table**: the base's and the working tree's line numbers of two
  files overlap, so a hunk would be placed in a stranger's body. Rejected; the marker rows carry the path.
