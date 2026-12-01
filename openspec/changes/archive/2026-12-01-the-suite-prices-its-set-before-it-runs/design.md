# Design: the-suite-prices-its-set-before-it-runs

## Decisions

### D1 — The figure is carried in a record under the scratch root, keyed by the case and its declaration's digest

The suite already measures every case (`--times`, the per-group summary) and throws the figure away. Three ways to
keep it were weighed:

- **A committed table** (`tools/loop/tests/costs.tsv` in the tree) — rejected. It is a tree the suite never runs on
  again: every landing that moves a file a case declares invalidates a row, so the table would be stale in exactly
  the case it is read for, and a stale figure is worse than none.
- **A figure read from the latest gate log** (`.pi/…/gate.log`) — rejected. The gate log records the step, not the
  cases, and a log is a child's artifact with no owner and no cleanup.
- **A record beside the suite's own scratch root** (chosen) — `$LOOP_TMP_DIR/selftest-costs.tsv`, one row
  `<case>\t<digest>\t<seconds>`, rewritten at the end of a run from the figures that run measured. It is derived
  data: `loop-clean.sh`'s scratch sweep removes it with the tree it sits in, a host that loses it pays one unpriced
  run, and no landing has to keep it green.

The key is the digest the suite already computes for a case's declared file set (`driver#everyCaseDeclaresTheFilesItCanReach`
is the declaration's own case); a row whose digest no longer matches is ignored rather than trusted, which is the one
property a stale row must not have.

**Risk**: a digest over declared files misses a change in a file a case reaches through a script its declaration does
not name — the figure is then too low and the projection under-states. The bound in D2 is what makes an under-stated
projection survivable: the case bound (`LOOP_CASE_MAX_SECONDS`) still ends a case that runs long, and the step bound
still ends the step. A figure is a prediction, never a bound.

### D2 — A bound on the set, defaulting to the gate's step bound, refused before the first case

Alternatives for "a child should not wait blind":

- **Report only, no refusal** — rejected: a report after 40 minutes is what exists today (`driver#theSummaryNamesWhatEachGroupCost`).
  The complaint is the wait, and a printed line that arrives when the wait is over answers nothing.
- **Refuse by the case count** (a ceiling on cases) — rejected: cases differ by two orders of magnitude (0.4 s for
  `usage#`, 391 s for one `run#` case), so a count bounds nothing.
- **Refuse by the projection** (chosen) — `LOOP_SELFTEST_SET_MAX_SECONDS`, default the gate's step bound
  (`LOOP_GATE_STEP_MAX_SECONDS`, 1800 s), exit 2 with the dearest cases named. The pool is not the bound's business:
  #1145 owns the pool rule, and this change only names the pool each figure was computed for, so the two costs are
  read apart.

**Risk**: a legitimate large selection (the full set before an archive) can exceed the default and must be raised by
the caller. That is deliberate — it is the one place a person says "I know what this costs" — and the line records the
ceiling it accepted, so the evidence log carries the choice.

### D3 — No change to how a case runs, and no sharding by file

Sharding the 29 case files into 29 processes was weighed and rejected: the pool already runs cases concurrently and
the suite's bottleneck is the sum of the case work, not the dispatch (597 forks against 22 138 s of case time).
Sharding buys nothing and costs the case id's single dispatcher and the lock's one-owner rule. Likewise no case body
changes: `#1100` moved the bodies without touching one, and a change that touched them here would pay the whole set
for a harness fix.

## State, concurrency and lifecycle

- The record is written by the one suite that holds the tree's lock (`loop-selftest.sh`, the lease at
  `selftest_lock_take`), so there is one writer and no interleaving. A suite that runs a single named case holds no
  lock: it reads the record and does not write it, so a mutation harness's hundreds of single-case runs never race
  the table.
- Nothing here is threaded, dispatched or held across a call: the record is read once after the selection is
  resolved and the pool is resolved, and written once in the trap-free tail of a run that ran at least one case.
- A run ended by a signal writes no row (`SIGTERM`/`SIGHUP` are already the suite's teardown path); a partial table is
  therefore impossible by construction and a half-written row is caught by the tab/column count.

## Open decisions

none

## Verification

- Each rule's case is written first and run on HEAD, where it must fail: the projection case for want of a
  projection, the digest case for want of a key, the refusal case for want of a bound. The red log and the green run
  both land under `evidence/`, and one mutation per rule is applied and restored with the `revert-check` discipline
  (the projection line dropped; the digest replaced by the case id; the bound read and ignored).
- `bash tools/loop/tests/loop-selftest.sh --case 'driver#theSetIsPricedBeforeItRuns'` and its siblings, focused.
- The whole suite once before the change is called complete, and `bash tools/loop/tests/loop-mutations.sh --check`
  for the harness the suite proves.
- No device path: the delta is the shell harness, and `guidelines/Build.md` §2's scope block makes the structural
  checks and the suite the whole of its verification.

## The guideline this changes

LOOP-ROUTE: guidelines/BuildGate.md §2c

`guidelines/BuildGate.md` §2c owns the gate's timing record. Its paragraph gains the rule that a selection is priced
before it runs and that a set over its bound is refused, with the 2026-12-01 table as the baseline the next reading
compares against. `tools/loop/loop.conf`'s comment beside the new key carries the derivation, as the profile's other
bounds do.
