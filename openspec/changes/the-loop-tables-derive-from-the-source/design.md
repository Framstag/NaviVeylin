# Design — derive the declarations, keep only the decisions

## Context

The four tables describe facts the sources already carry: function definitions, source statements, `loop_emit`
sites, top-level assignments and `progress` sites. The suite already parses those facts in the driver cases to
compare them; the comparison exists only because a hand copy exists. Constraints:

- The engine stays shell; only the derived view is typed, in `tools/loop/core/` already compiled once per source
  digest (`lib.sh` `loop_core`).
- Every case drives the real scripts; the derived view is read through a CLI (`loop_core tables`), so it keeps the
  same harness and selection.
- No change to command lines, exit codes or human output of any engine script.

## Goals / Non-Goals

**Goals:** one home per fact; a behaviour change edits the source only; a stale declaration cannot reach `main`;
one generator whose cases are unit-level `core#` cases.

**Non-Goals:** changing the engine's behaviour; removing any guard; the line-bound question (owned by
`the-engine-bound-table-retires`); the case index and `# files:` declarations (owned by
`the-case-has-one-declaration`).

## Decisions

### D1 — The generator is a verb in the existing Java core

Alternatives:

- **Shell/awk parser in `lib.sh`** (rejected): a second shell parser of shell, with no unit cases and a process per
  parse, and the exact fragility that creates the shadow tables.
- **A separate Python tool** (rejected): a new runtime prerequisite and a second tooling language; the core is
  already compiled, cached by digest and unit-tested.
- **A Gradle task** (rejected): the loop tooling names no Gradle module and `tools/loop/**` is its own gate.

Chosen: `tools/loop/core/Tables.java` exposed as `loop_core tables <verb>`, dependency-free, with `core#` cases.

### D2 — Derive at check time; commit no generated copy

Alternatives:

- **Generate and commit the tables, fail when they differ** (rejected): it leaves a file to edit in every change,
  which is the current tax.
- **Regenerate on edit via a wrapper** (rejected): every editor, script and human must remember the wrapper; a
  direct edit still drifts.

Chosen: the verb prints the derived view; the driver cases compare it against the tree directly; no generated file
is tracked.

### D3 — Only human decisions remain in the tables

Alternatives:

- **Keep the tables but auto-update the derived columns** (rejected): the table remains the second home and its
  presence invites manual edits.
- **Delete the tables entirely** (impossible): `events.tsv` carries the human line format, and a note beside a
  non-obvious decision is worth keeping.

Chosen: derived columns are deleted; `events.tsv` keeps the format column (a decision the source does not carry);
the bound/note columns leave in `the-engine-bound-table-retires`.

## Risks / Trade-offs

- **The generator parses shell text and can misread an unusual definition** → a case exercises each shape (exported,
  readonly, function with body on one line) and the driver cases cross-check the derived set against the suite's own
  `loop_shell_cases` list.
- **A `# files:` declaration cites an owner name that no longer exists** → the case-name check and the driver case
  read the same derived set; the case-index refactor is separate.
- **One more process per check** → the core runs once per invocation and the driver suite already invokes it; measured
  in the change's evidence.

## Migration Plan

1. Land the `tables` verb and its `core#` cases (no deletion yet).
2. Switch each comparator case to the derived output; then delete the corresponding hand column/table in one task
   per table.
3. Update `guidelines/Backlog.md` §7 and `guidelines/BuildGate.md` §2a.

Rollback: revert the commit; the tables and their comparator cases return byte-for-byte.

## Verification

- `core#` cases for the verb; `driver#` cases for each derived set; mutation record in
  `tools/loop/tests/loop-mutations.sh` that drops an owner from the derived output and requires
  `driver#theOwnersAreDerivedFromTheFunctions` to fail, then restore and rerun green.
- No visual requirement and no device surface; the stationary-emulator/device step does not apply.
- The full loop self-test once before the change is complete; the delta touches no Gradle-compiled file.

## Open decisions

none
