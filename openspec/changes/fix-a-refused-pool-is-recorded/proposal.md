# Proposal — the gate's refused pool lever is recorded where its measurement lives

## Why

**Root cause.** `guidelines/Backlog.recipes.md:933-948` (section 7b) records the pool's default
(`LOOP_GATE_POOL_JOBS=4`) and the #801 measurement that made the four independent suites overlap (10 s serial,
3 s at a pool of 3), and `tools/loop/loop.conf:424-433` records the key's mechanics, but on the base commit no
place in this tree recorded that **raising** the pool was measured and refused:
`tools/look.sh 'raise the pool|raising the pool|wider pool|pool buys|pool.*refus' --path guidelines` prints
`0 matches in 0 files`. A reader who reaches the key meets only "default 4" as the reason for the value, so every
pass that considers the obvious speed-up re-derives the same measurement from the run records.

**Evidence, verified against the tree (issue #946).** The profile is the one the archived #944 proposal records
(`openspec/changes/archive/2026-11-17-fix-the-base-red-is-measured-when-a-gate-needs-it/proposal.md:12-17`):
`tools/loop/gate.sh --base-red --base c3545cfc07b6` on 2026-11-16 timed **59 steps in 1 772 s of step time**.
Five steps of 60 s or more hold **1 540 s (87 %)** — `tools/loop/tests/loop-selftest.sh --from-git` 828 s,
`./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache` 423 s, and the next three at 109 s, 99 s and 81 s —
and each is a single process, so a wider pool cannot shorten one; the 46 steps under 10 s hold **54 s (3 %)**, and
that is the entire surface the pool can overlap. The key is read at
`tools/loop/gate.sh:140-141` on this base (the item's `:128` moved; the condition is unchanged), with `4` as the
fallback. Raising it from 4 to 8 or 16 therefore moves the pre-flight's wall clock by seconds at best while it
multiplies the host's load and the flakiness of the wall-clock cases (`run#aHupTheRunNeverTookIsAnsweredAtTheCasesOwnClock`).

**The red test.** `evidence/pool-refusal-probe.sh` is a text probe that reads the body of section 7b
(`guidelines/Backlog.recipes.md:315`) from its heading to the next `## ` heading, and requires the refusal, its
issue and the profile's figures in it. Run against the section as the base commit `8e3861c4` carries it
(`git show 8e3861c4c0c8bff22a36ff291e30385b7497f420:guidelines/Backlog.recipes.md` into a scratch root, which is
how a red read is taken without reverting the tree) it reports `tests=1 failures=1`, missing `'#946'`, `'raising the
pool'`, `'59 steps'`, `'1 772'`, `'1 540 s (87 %)'` and `'54 s (3 %)'` (`evidence/red-on-HEAD.xml` and its log,
timestamp in the tally's own `run` property). It is text evidence, not a declared case — the section it reads is the
one this change writes, so a permanent case over it would be the refusal wearing a case's name, the reading
`fix-a-refused-lever-is-recorded` recorded for its own probe.

**The requirement the item contradicts.** None is added: `openspec/specs/agent-issue-loop/spec.md:4082-4086`,
"The gate runs the steps that share nothing together", states that suite steps run up to `LOOP_GATE_POOL_JOBS` at a
time and records no value; the value is the profile's (`tools/loop/loop.conf:432`). This change moves no behaviour,
so it carries no `specs/` delta and changes no requirement.

**The guideline that owns the rule.** `guidelines/Backlog.recipes.md:315` "What an item costs, and the bounds on it"
(section 7b) owns the pool's default and the #801 measurement; the paragraph at `:933-948` is where the lever is
reached, so section 7b gains the record. `tools/loop/loop.conf:424-433` states the key's mechanics for any project
that copies the profile, and `openspec/specs/agent-issue-loop/spec.md:4082-4086` states that the suites run up to
the key; a second statement of the measurement in either would be the rule stated twice
(`openspec/specs/documentation-ownership/spec.md:259`, "A rule that spans documents names one home").

## What Changes

- `guidelines/Backlog.recipes.md:948` (section 7b) — one paragraph, after the paragraph that owns the pool's
  mechanics and #801 measurement and before "A gate step is held to a bound of its own": raising
  `LOOP_GATE_POOL_JOBS` above 4 is refused, with the 2026-11-16 profile (59 steps, 1 772 s, the five expensive steps
  at 1 540 s / 87 %, the 46 small ones at 54 s / 3 %), the wall-clock and flakiness cost of a wider pool, the value
  unchanged at 4, and `gate#thePoolSizeIsPaidForByTheStepsItOverlaps` named as the case a future revisit owes.
- `openspec/changes/fix-a-refused-pool-is-recorded/evidence/` — the probe, its red and green tallies, and the
  structural checks.

Nothing else: no case, no fixture, no profile key and no shell file outside this change's own `evidence/` changes.
Additive prose; the only rollback is reverting the paragraph, and the probe then reports `tests=1 failures=1` again.

surface: 0 cases added, 0 rewritten, 0 fixtures realigned, 0 requirements added, 1 paragraph in 1 guideline
section — `tools/look.sh 'LOOP_GATE_POOL_JOBS' --files` → 14 files and 25 matches before the delta, of which only
`guidelines/Backlog.recipes.md` section 7b gains text; `tools/look.sh 'raise the pool|raising the pool|wider pool|
pool buys|pool.*refus' --path guidelines` → 0 matches before the delta.

## Impact

Additive, prose only: no compiled file and no shell file the gate runs, so no build and no Gradle task is owed. The
structural checks of the file this change edits stand in for the build, and the gate child runs the profile's full
selection over the completed tree.

- `guidelines/Backlog.recipes.md:948` — one paragraph in section 7b.
- `openspec/changes/fix-a-refused-pool-is-recorded/evidence/` — the probe and its tallies.

**Rollback.** Reverting the paragraph restores the section byte for byte; `evidence/pool-refusal-probe.sh` then
reports `tests=1 failures=1`, which is the signal the record is gone.

## Open decisions

none — the item's `ITEM_DECISION` block records `none`, and the item's own direction is the one this change takes:
record the refusal, do not move the pool.
