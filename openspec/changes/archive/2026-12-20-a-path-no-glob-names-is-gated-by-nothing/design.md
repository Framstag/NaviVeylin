# Design — a census makes a path no glob names red, not silent green

## Root cause

The gate selects the steps a delta owes by matching each changed path against the profile's glob pairs
(`tools/loop/gate.sh:330`, `owe_pairs`) and compiled patterns, and when no glob matches it prints
`LOOP-GATE: nothing owed` and exits 0 (`tools/loop/gate.sh:473`). The profile has no step owed by every path and
nothing compares the whole tracked file set with the glob table, so a tracked path no glob names owes no step and its
delta's green is indistinguishable from a measured one.

## The single fix

A read-only census, `tools/check-gate-coverage.sh`, compares `git ls-files` with the profile's three gate lists
(`LOOP_GATE_SUITES`, `LOOP_GATE_FIRST_STEPS`, `LOOP_GATE_COMPILED_PATTERNS`) using the gate's own glob rule, and
reads `tools/gate-coverage-allow.txt` for paths the gate deliberately does not measure. A path neither names is printed
as `LOOP-GATE-COVERAGE-UNNAMED: <path>` with exit 1; an absent allowlist, a row with no path and a row with no reason
are refused with exit 2. A glob of `*` is not a name: it says every path owes a step, so counting it as a name would
excuse every path from the step that measures it. `LOOP_GATE_FIRST_STEPS` carries the census behind `*`, so every
delta with a tracked path owes it before the build and the suites; the profile also names the census script and its
allowlist in `LOOP_GATE_SUITES` so the census's own paths are named by globs.

## Blast radius

Two new files (`tools/check-gate-coverage.sh`, `tools/gate-coverage-allow.txt`), the profile
(`tools/loop/loop.conf`), the gate suite's case file and index (`tools/loop/tests/cases/gate.sh`,
`tools/loop/tests/loop-case-index.sh`), one mutation record (`tools/loop/tests/loop-mutations.sh`), the restated bound
in `tools/loop/layout.tsv`, one paragraph in `guidelines/Backlog.recipes.md` section 7c, and the spec delta under
`openspec/changes/a-path-no-glob-names-is-gated-by-nothing/specs/agent-issue-loop/spec.md`. No compiled file changes;
the structural checks selected by the gate's plan and the loop's shell suite stand in for the build gate.

## Alternatives eliminated

- **Glob every path that is unnamed today.** It leaves the next new file under `tools/tests/` or any other tree
  unnamed and silent, which is the class the census exists to make red.
- **Refuse every `nothing owed` answer in the gate.** That would break the legitimate empty delta (for example a change
  whose only paths are already archived or ignored), which an existing case asserts; the profile's `*` pair closes the
  empty branch for any delta with a tracked path without changing what an empty delta prints.
- **Allowlist `tools/**` as a family.** The issue names the missing census and the unnamed tools files as the class to
  report; a family row would hide a new tool or a new selftest script. Exact rows under `tools/` make a new file a
  finding rather than a silent member of a family.

## Open decisions

none
