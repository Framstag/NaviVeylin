# Proposal — a moved group file's declared rows are the bodies it holds

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Observed.** Each group file's `loop_shell_cases` is printed from `$tmp/rows`
(`tools/loop/tests/split-cases.sh:245`) — the log the move pass appends to at `:226` while it walks the **source** cases
file — and never from the bodies that landed in the file it just wrote. No path in the tool reads the declaration back:
the assertion (`:276-301`) compares `ids_now` before and after (`:177-183`, a `^case_` scan of the files the profile
names) and each logged row against `list_now` (`:130-136`, the same scan), so the one set the suite selects from —
`loop_shell_cases`, read immediately after its own source by `tools/loop/tests/loop-selftest.sh:504-517` — is written
blind and checked by nothing.

**Measured on the base `f5ab5137`** (2026-11-30), the scan #1137 realigned now agrees with the declaration, so the
number this item's predecessor measured is gone and the mechanism is what is left:

```
$ bash tools/loop/tests/split-cases.sh --list | awk 'END{print NR}'            # 595 rows
$ bash tools/loop/tests/split-cases.sh --list | cut -f1 | sort -u | awk 'END{print NR}'   # 595 ids
$ bash tools/loop/tests/loop-selftest.sh --list | awk 'END{print NR}'          # 595 declared ids
```

Three readings agree on a tree nothing has moved; they still agree after a move the tool accepted with a file whose
bodies outnumber its declared rows, because each of them counts bodies or the index and none of them counts the
declaration the group file carries.

**Root cause.** The declared set of a group file is derived from the pass's expectation of what it moved (the row log
it keeps beside the text, `:226`), not from the file that received the text (`:229`), and no reader in the tool reads a
`loop_shell_cases` block — so a body that lands in the file without a row in that log is declared nowhere, the suite
selects nothing for it, and the move exits 0.

**Red test.** `driver#theCasesMoveWithoutARead` (`tools/loop/tests/loop-cases.sh:14033`) gains the declaration arm: a
fixture whose first body closes on the line that carries its last statement (`  :; }`), which the pass's own end rule
(`$0 == "}"`, `:230`) does not recognise, so the next group's bodies are written into the first group's file with it.
The move is accepted on the base and refused by this change — `expected a refusal, got 'split-cases: moved 1 case(s)
of delta into tools/loop/tests/cases/delta.sh'` — recorded in `evidence/red-on-base.log` and
`evidence/red-on-base.xml`.

**What the change delivers.** Each group file's declaration is generated from that file's own
`^case_<group>_<Name>() {` bodies, in file order (`:240-258`); the moved rows leave the index's declared set from that
same reading rather than from the log (`:260-268`); and the assertion gains the set the suite uses (`:283-341`) — the rows the
file's own `loop_shell_cases` prints, read from the file, must be exactly the ids the file's bodies carry, or the move
restores the four files and exits non-zero. A second run on a split tree still prints `nothing to do`.

**Bound it does not claim.** It does not change which lines count as a body (that scan is #1137's), and it does not fix
the order the declarations are printed in, nor the index's own order (the design question still open on #1136).

**Owning requirement.** `openspec/specs/agent-issue-loop/spec.md`, "Moving part of the cases file is a stream, not a
reading" (`:7272`), modified. **Owning guideline.** `guidelines/Backlog.recipes.md`, the section "The gate and its suite".

**Surface.** `./tools/look.sh 'loop_shell_cases'` → 88 matches in 30 files of the change root: 52 of them in 8 live
files (`tools/loop/tests/loop-cases.sh` 32, `cases/report.sh` 3, `cases/run.sh` 3, `split-cases.sh` 4,
`loop-case-index.sh` 2, `loop-selftest.sh` 3, `guidelines/Backlog.recipes.md` 2, the capability spec 3) and the other
22 files under `openspec/changes/archive/`. Surface for this plan: 1 case rewritten (`driver#theCasesMoveWithoutARead`,
two arms added), 0 cases added, 3 fixtures it writes realigned, 1 tool rewritten in place, 1 guideline section edited,
1 capability delta — `./tools/look.sh 'loop_shell_cases'`.
surface: 1 case rewritten (2 arms added), 0 cases added, 3 fixtures the case writes realigned, 1 tool rewritten in place, 1 guideline section edited, 1 capability delta — ./tools/look.sh 'loop_shell_cases'
