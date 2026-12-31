# Design — one definition per case; the rest is derived

## Context

The suite already knows every case body (one function per case in `cases/*.sh`). The index duplicates that knowledge
in two regions and the `# files:` comments duplicate the helper/phase map. Constraints:

- Every case name, selection flag (`--list`, `--case`, `--group`, `--files`, `--shard`, `--tier`), exit code and
  summary line stays unchanged; the 784-case suite is the contract.
- The chunk rule (1 200 lines) is a readability bound and stays.
- `driver#everyCaseDeclaresTheFilesItCanReach` and its mutations stay as behaviour, pointed at the derived debt.

## Goals / Non-Goals

**Goals:** one place to add a case; no hand index; debt that cannot drift from how the run reached the files; one
tool that cuts chunks.

**Non-Goals:** changing case bodies or assertions; moving decision cases to the typed core (#1403's change owns
that); changing CI's group matrix; making a whole-suite run cheaper.

## Decisions

### D1 — Declare a case by its function name, not a separate marker

Alternatives:

- **An explicit `# case: run#name` header above each function** (rejected): a second declaration again, and one a
  reader can forget.
- **A generated index committed to the tree** (rejected): the index file still changes on every case addition.

Chosen: the function naming convention `case_<group>_<name>()` is the declaration; the suite derives
`<group>#<name>` and the dispatcher calls the function by that derived name.

### D2 — Derive debt from the phase trace, keep the coarse set as fallback

Alternatives:

- **Keep hand `# files:` comments updated by the author** (rejected): measured wrong on 188 of 222 traced cases
  (#1779).
- **Static scan of every path named in the body** (rejected): misses scripts reached through a helper the body
  does not name; #1380 and #1778 show the gap.

Chosen: the phase trace (#1778) maps reached phases through `phases.tsv` owners (#1779) and the declaration check
reads it in both directions (#1780); a case with no trace row keeps the coarse helper/body set so a fresh clone is
never red for a missing table.

### D3 — Chunks cut by the existing chunker, not a hand list

Alternatives:

- **Keep hand chunk files with declared rows** (rejected): another list to update and a bound that reddened main
  twice (#1762).
- **One file per group with no bound** (rejected): the 9 151-line `run` group is unreadable and exceeds context.

Chosen: `chunk-cases.sh` cuts the ordered definitions at the 1 200-line bound; the chunk files carry bodies only.

## Risks / Trade-offs

- **Function names are an implicit contract** → the suite refuses a body whose function name does not match the
  declared shape, and the driver case names the offender.
- **The derived dispatch loses an arm's bespoke setup** → the suite compares the derived dispatch with the old arm
  table once, in a case that fails on any mismatch; a case that needs setup does it in its body.
- **The trace table may be absent on a fresh clone** → D2's fallback keeps the suite green and the driver case says
  which mode it read.
- **Chunk re-cutting renames files mid-change** → the chunker runs once per change, not per edit; the gate reads the
  result.

## Migration Plan

1. Derive the declared set and dispatch from function names; keep the index file as a generated assertion until the
   old rows are removed.
2. Add the trace-backed debt resolution and remove the `# files:` comments in one group at a time (a task per group
   that changes most, as a separate slice if too wide).
3. Remove the two index regions and update the guidelines.

Rollback: revert the commit; the index file and `# files:` comments return.

## Verification

- Driver cases listed above; `driver#everyCaseDeclaresTheFilesItCanReach` still green over the derived debt; one
  mutation record per new refusal (a case body with no derived name; a declared name with no body).
- `tools/loop/tests/loop-selftest.sh --list` count before and after is equal (784 at baseline, 2026-12-31).
- No visual requirement and no device check; no Gradle-compiled file changes.

## Open decisions

none
