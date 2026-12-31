# Proposal — a case is declared once, by the function that holds its body

## Why

**Measured 2026-12-31 on the committed tree.** Adding one shell case today requires touching four hand-maintained
places, plus the file-debt comment:

1. the case body in `tools/loop/tests/cases/<group>.sh` (or a chunk `run-N.sh`);
2. a row in `LOOP_SHELL_CASES` in `tools/loop/tests/loop-case-index.sh`;
3. an arm in `loop_run_shell_case` in the same file;
4. a `# files:` line in the case body declaring every engine file the case can reach;
5. the chunk the case fits in (a group is cut at 1 200 lines; a new `run#` case goes to the last chunk).

The index is 912 lines and was edited in **156 commits in December 2026**; the chunk bound and the `# files:`
declarations drift:

- `#1762`: a new `run-10.sh` chunk had no `layout.tsv` row and its `order` cell was invented twice; `run-1.sh` and
  `run-9.sh` were over the 1 200-line bound; the agent had verified against remembered cases.
- `#1779`: measured on a 222-case trace, **188 of 222** `run#` cases' `# files:` declarations name the wrong owner
  set.
- `#1380`, `#1778`, `#1779`, `#1780`: the declaration check reads only body-named paths and a helper map, so it can
  name scripts no phase runs and omit owners a run reaches.

The declaration is a second description of a fact the case body already contains.

## What Changes

- **One definition per case.** A shell case is declared by its function definition
  (`case_<group>_<name>() { … }`); the declared set and the dispatcher arm are derived from the definitions at suite
  start, so the two regions of `loop-case-index.sh` leave.
- **Debt derived from the phase trace.** A case's owed files come from the phases its run reached, through
  `phases.tsv`'s owner column (the three accepted children #1778/#1779/#1780), with the existing coarse helper/body
  set kept where no trace row exists. The hand `# files:` lines leave.
- **Chunks are cut, not hand-maintained.** `tools/loop/tests/chunk-cases.sh` computes each chunk's slice from the
  ordered definitions and the 1 200-line bound; the chunk files carry no hand list of rows.
- **Scope**: `tools/loop/tests/**` (suite, cases, index, chunker, driver cases), `tools/loop/layout.tsv` row
  restatements, and the guideline paragraphs that describe the index (`guidelines/Backlog.md` §7,
  `guidelines/Backlog.recipes.md` §7c). No engine behaviour, no command line, no exit code, no device.
- **Additive to the suite's behaviour, breaking to the index file's shape**: every case name, selection flag and
  exit code is unchanged. Rollback: revert the commit; the index and `# files:` lines return.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

- `agent-issue-loop`: two ADDED requirements — a case is declared by its own definition, and a case's file debt
  follows the phases its run reached.

## Impact

- `tools/loop/tests/loop-case-index.sh` — retired (its two regions derived); `loop-selftest.sh`, `loop-cases.sh` —
  read the derived set and dispatch; `chunk-cases.sh` — cuts chunks by the bound; `cases/*.sh` — one function per
  case, no `# files:` comments.
- `tools/loop/tests/cases/driver.sh` — cases for the derived set, dispatch, chunk cut and debt; new cases declared
  once each.
- `tools/loop/tests/loop-mutations.sh`, `layout.tsv` — the records and bound restatements this change owes.
- `guidelines/Backlog.md` §7, `guidelines/Backlog.recipes.md` §7c — the paragraphs naming the index and the
  declaration check.
- Gate: `tools/loop/tests/loop-selftest.sh` (driver group first, full suite once). No Gradle-compiled file is
  touched; no device check is owed.

surface: 784 cases, the 912-line two-region index and the per-case `# files:` comments; counted with
`bash tools/loop/tests/loop-selftest.sh --list | wc -l` and `grep -c "'# files:" tools/loop/tests/cases/*.sh`
