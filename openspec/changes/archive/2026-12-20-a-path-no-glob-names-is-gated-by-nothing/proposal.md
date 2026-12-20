# Proposal — a path no glob names is gated by nothing

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Root cause.** A delta's steps are selected from the paths it touched by matching each path against the profile's
`<glob>|<command>` pairs (`tools/loop/gate.sh:330`, `owe_pairs`) and `LOOP_GATE_COMPILED_PATTERNS`. When no glob
matches, `owed` stays empty and the gate answers `LOOP-GATE: nothing owed — no path this profile gates changed since
<base>` in green (`tools/loop/gate.sh:473`) — the same green a measured delta prints. Nothing compares the tree's file
set with the profile's globs, and `LOOP_GATE_FIRST_STEPS` (`tools/loop/loop.conf:1342`) carries no step owed by every
path, so a path no glob names owes no step and nothing reports it.

**Evidence, verified against the tree.** A throwaway repository whose only changed path is `payload.bin` answers the
gate's plan with `LOOP-GATE: nothing owed — no path this profile gates changed since <base>` on base
`220f852b7f8ea8d55a06ba5c840f15f0edeb7872` (`evidence/red-probe.txt`). The red case
`gate#aPathNoGlobNamesIsRedNotGreen` fails on the base with the change absent:
`a path no glob names owes the census that names it: LOOP-GATE: nothing owed ...` — XML `tests="1" failures="1"`
(`2026-12-20T02:47:24Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. With an empty allowlist the census names 180 of 17 640
tracked paths (`evidence/census-empty-allow.txt`) — the class this change makes a finding; with the change's allowlist
it reports `tracked=17640 named=17460 allowlisted=180 unnamed=0` (`evidence/census-final.txt`).

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the gate's selection of the steps
a delta owes; `guidelines/Backlog.recipes.md` section 7c "The gate and its suite" carries the paragraph this change
adds. The requirement added is `A tracked path no glob names is refused`.

surface: 1 case added, 38 existing gate cases' profile copies rewritten to `fixture_conf`, 3 profile pairs added
(`*|bash tools/check-gate-coverage.sh`, `tools/check-gate-coverage.sh|bash tools/check-gate-coverage.sh`,
`tools/gate-coverage-allow.txt|bash tools/check-gate-coverage.sh`), 2 new files (`tools/check-gate-coverage.sh`,
`tools/gate-coverage-allow.txt`), 1 mutation record, 1 guideline paragraph and 1 spec requirement —
`tools/look.sh 'LOOP_GATE_FIRST_STEPS|nothing owed' --path tools/loop` printed `LOOK: 24 matches in 6 files`
(24 sites against 300 worker turns, under the tenth-of-turns bound of 30).

## What changes

- `tools/check-gate-coverage.sh` — read the profile's three gate lists and `tools/gate-coverage-allow.txt` without
  executing the profile; match with the gate's own glob rule; print every tracked path neither names as
  `LOOP-GATE-COVERAGE-UNNAMED: <path>` and exit 1; refuse an absent allowlist, a row naming no path and a row with no
  reason with exit 2 (`LOOP-GATE-COVERAGE-REFUSED`). A glob of `*` does not count as naming a path.
- `tools/gate-coverage-allow.txt` — the explicit allowlist: family rows for the trees no step measures and exact rows
  for the root and `tools/` files that no glob names, each carrying its reason.
- `tools/loop/loop.conf` — add the census pair to `LOOP_GATE_FIRST_STEPS` behind `*` (every path owes it) and the two
  self-naming pairs for `tools/check-gate-coverage.sh` and `tools/gate-coverage-allow.txt` to `LOOP_GATE_SUITES`.
- `tools/loop/tests/cases/gate.sh`, `tools/loop/tests/loop-case-index.sh` — the guard
  `gate#aPathNoGlobNamesIsRedNotGreen`, the `fixture_conf` helper that keeps a throwaway fixture's profile from owing
  the census, and the case's dispatch arm.
- `tools/loop/tests/loop-mutations.sh` — mutation 54.12 removes the `*` census pair from `LOOP_GATE_FIRST_STEPS` so
  the named case must notice.
- `tools/loop/layout.tsv` — restated bound for the grown case file.
- `guidelines/Backlog.recipes.md` section 7c — the paragraph recording the rule.
- `openspec/specs/agent-issue-loop/spec.md` — the requirement and its scenarios, through this change's delta.

## Impact

Additive and confined to the loop's gate selection, its test suite, the guideline and the capability spec. No
compiled file and no runtime app code changes; the structural checks selected by the gate's plan and the loop's shell
suite stand in for the build gate. Rollback is the inverse of the listed files; no data or migration is involved.
