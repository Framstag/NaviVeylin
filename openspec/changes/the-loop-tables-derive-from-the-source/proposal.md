# Proposal — the engine's declaration tables are derived from the source, not hand-copied

## Why

**Measured 2026-12-31 on the committed tree.** The loop's engine is described by four tables that duplicate facts
its sources already carry:

- `tools/loop/layout.tsv` — `order`, `owns` (every function name in exact spelling) and `kinds` per script, 88 lines;
- `tools/loop/shared.tsv` — 251 cross-file names, the file that assigns each and the files that read it;
- `tools/loop/phases.tsv` — 12 phase rows naming each phase's `owner`, `reads`, `writes`, `statuses`;
- `tools/loop/events.tsv` — 165 lines declaring event kinds, fields and renderings.

Each row is a hand-written shadow copy of something the shell source or the core already contains, and the driver
cases (`driver#everyEngineScriptIsInTheTable`, `driver#anOwnedFunctionIsInItsOwnersFile`,
`driver#theSharedNamesAreDeclared`, `driver#aKindIsEmittedOnlyByItsOwner`, `driver#theSourceOrderIsDeclared`,
`driver#aPhaseIsDeclaredRunningOrWaiting`) compare the copy against the source. A behaviour change must therefore
update the source **and** every copy it touches, or main goes red:

- **220 commits touched `layout.tsv` in December 2026**, 156 touched `tools/loop/tests/loop-case-index.sh`, 157
  touched `tools/loop/tests/loop-mutations.sh`; 125 of the 322 commits touching `tools/loop` in that month carry a
  fix/repair subject.
- Follow-ups to one change are routine: `#1772` needed `aa472b6a6` (layout rows), `08a26117a` (case count) and
  `2caaa6bd8`; `#1749` needed four commits including a prompt-bound row.
- `#1762` records four red pushes to `main` in one night, every failure a declaration: a missing `layout.tsv` row, an
  invented `order` cell, a chunk over the 1 200-line bound, a prompt bound.

The table did not remove the coupling; it moved it out of the code into a second hand-maintained copy.

## What Changes

- **A derived view of the engine, computed at check time.** A verb in the loop's typed core (`tools/loop/core/`)
  reads the engine scripts and emits the facts today copied by hand: `owns` (top-level function definitions, one name
  to one file), `order` (the order `run.sh` sources its siblings), `kinds` (event kinds each file emits with
  `loop_emit`/`progress`), `shared` (top-level assignments and their cross-file readers), and phase owners
  (`progress` sites mapped to the script whose body performs the phase).
- **The comparator cases compare the derived view with the behaviour, not with a checked-in table.** The derived
  facts are never committed; a change that moves a function, adds a phase or reads a name across files edits the
  source and nothing else.
- **The hand-copied cells are deleted** (`layout.tsv`'s `owns`/`kinds`/`order`, the whole of `shared.tsv` and
  `phases.tsv`, and the owners/renderers regions of `events.tsv`). What remains in a file is a human decision only —
  and the line-bound decision retires in `the-engine-bound-table-retires`.
- **Scope**: `tools/loop/**` and the two guideline sections that describe the tables (`guidelines/Backlog.md` §7,
  `guidelines/BuildGate.md` §2a). No app code, no native code, no Gradle change, no dependency, no device.
- **Additive to behaviour, breaking to the tables' internal columns**: the engine's command lines, exit codes and
  human output are unchanged. Rollback: revert the commit; the hand tables and their comparator cases return.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

- `agent-issue-loop`: two ADDED requirements — the engine's declarations are derived from its sources, and no
  checked-in copy of those facts exists.

## Impact

- `tools/loop/core/` — the derived-lists verb and its cases (`core#…`), compiled once per source digest as today.
- `tools/loop/layout.tsv`, `tools/loop/shared.tsv`, `tools/loop/phases.tsv`, `tools/loop/events.tsv` — hand-copied
  cells/rows removed.
- `tools/loop/tests/cases/driver.sh` — the comparator cases read the derived output; each new case is declared once
  until `the-case-has-one-declaration` lands.
- `tools/loop/tests/loop-cases.sh`, `loop-case-index.sh`, `loop-mutations.sh`, `layout.tsv` — the cases this change
  adds and the bound restatements its own edits owe.
- `guidelines/Backlog.md` §7 and `guidelines/BuildGate.md` §2a — the two paragraphs naming the tables as hand
  declarations.
- Gate: `tools/loop/tests/loop-selftest.sh` (focused `--group driver --group core`, then the full suite once). The
  delta compiles no Android or Java build target; no Gradle build and no device check are owed
  (`guidelines/Build.md` §2, the scope block).

surface: 4 declaration tables and their comparator cases; counted with
`grep -c . tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/phases.tsv tools/loop/events.tsv` and
`grep -c 'case_driver_' tools/loop/tests/cases/driver.sh`
