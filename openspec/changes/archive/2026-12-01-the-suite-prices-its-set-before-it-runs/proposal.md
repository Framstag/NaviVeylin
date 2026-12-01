# Proposal: the-suite-prices-its-set-before-it-runs

## Why

The suite that proves the loop is the longest wall a `tools/loop/**` item pays, and no reader knows that wall before
it is spent. Measured on 2026-12-01, a full run of all **597** cases in a detached worktree at `d0de2cc8`:

| group | cases | elapsed sum | share |
|---|---|---|---|
| `run#` | 199 | 15 245 s | **68.9 %** |
| `prompt#` | 24 | 1 394 s | 6.3 % |
| `report#` | 53 | 983 s | 4.4 % |
| `state#` | 39 | 979 s | 4.4 % |
| `worktree#` | 36 | 843 s | 3.8 % |
| `prescreen#` | 46 | 832 s | 3.8 % |
| `clean#` | 16 | 586 s | 2.6 % |
| the other 15 groups | 184 | 1 276 s | 5.8 % |

The host was a 16-vCPU box under load 45-50 while it ran (a live gate at `--jobs 4` plus two `run.sh` sessions), so
the absolute figures are ~3x inflated; the quiet-host figure the suite's own header records for the whole set is
883 s, and the shares are what contention does not move. The same afternoon the item in flight ran the suite by hand
at `--jobs 4` inside `timeout 2400` — 201 cases in 19 minutes — had that step ended at the timeout, and started the
gate again (`gate-1144b.log` → `gate-1144c.log`); the pool rule that costs four of those is filed as its own item
(#1145) and is not this change.

The suite already measures each case: `--times` prints the figure beside the `PASS` line and the summary names what
each group cost (`driver#theSummaryNamesWhatEachGroupCost`). What it does not do is *use* the figure: nothing
carries it from one run to the next, nothing says what a selection will cost before the first case starts, and
nothing refuses a selection that cannot fit the caller's ceiling — so an item waits blind, and a step that overruns
is read afterwards, by a child whose whole budget went into it.

## What Changes

- **Every run writes what its cases cost** — one record under the suite's scratch root, keyed by case id and by the
  digest of the files the case's declaration names, so a figure is reused only while that case's own inputs are
  unchanged. Written by the run that already measures the figure; no new measurement pass, no token, no network.
- **A selection is priced before it starts** — the suite prints the projection, the count, the pool it assumes and
  the ceiling it read, before the first case's process group exists. A selection no figure covers runs unpriced and
  says so; nothing is refused for want of a measurement.
- **The set is bounded** — `LOOP_SELFTEST_SET_MAX_SECONDS`, defaulting to the gate's own step bound, and a selection
  whose projection exceeds it is refused before any case runs: exit 2, the figure, the bound, the pool it assumed,
  the dearest cases by figure. A caller that raises its ceiling above the projection gets the run it asked for and
  the line records that it did.
- **The refusal names the pool as a cause** — the same selection projected at the host's CPU count and at the pool
  the caller named, so #1145's four-times cost is visible at the moment it is paid, not in a log afterwards.

Out of scope, named so it is not read as covered: this change makes the wall **visible and bounded**, it does not
shorten it. `run#`'s 199 cases each drive a whole `run.sh` session, and cutting that is the engine's own work —
`#908` (the bounds and the protocol still stringly, two homes) and the core cases that would replace a driven
session. The measurement above is what a follow-up change will need to aim at; a cut aimed before it existed would
be a guess.

## Impact

Filed as tracker item #1146, shaped as this change (`tier B`) so the loop can pick it up once it is authorised. A
tracker item without a change or a proven cause is refused by `tools/issues/create.sh`, which is why the plan landed
here first.

- `tools/loop/tests/loop-selftest.sh` — the table writer, the projection, the set bound and its refusal, the line
  each already-measured run prints.
- `tools/loop/loop.conf` — `LOOP_SELFTEST_SET_MAX_SECONDS` with its rationale and the measurement it is derived from.
- `tools/loop/tests/cases/driver.sh` — the new cases (the projection, the digest key, the pool's terms, the refusal,
  the raised ceiling), declared with the files they read.
- `guidelines/BuildGate.md` §2c — the timing record gains the rule that a selection is priced, and the figures above
  as its baseline.
- No application code, no spec of the app, no device path: the delta is the harness alone, and it is **additive** —
  a caller that passes no ceiling and whose set fits runs exactly as today. Rollback is the revert of those four
  files; the record file lives in the scratch root and is removed with it.

## The surface

surface: 1 script and 1 case index changed, 1 cases file extended, 1 profile key added, 6 cases added, 1 document —
`tools/look.sh 'cost|projection' --path tools/loop/tests/loop-selftest.sh` for the readers and the writer,
`bash tools/loop/tests/loop-selftest.sh --list | wc -l` for the ids the new cases join (601 before this change, 607 after),
and `tools/look.sh 'LOOP_CASE_MAX_SECONDS|LOOP_SELFTEST_JOBS' --path guidelines/ tools/loop/loop.conf` for the bounds the
new key is derived from and must not duplicate.

## Evidence

- The table above, reproducible with `bash tools/loop/tests/loop-selftest.sh --times` in a worktree of its own and the
  `awk` over its log recorded in #1145's body.
- The red case each rule owes is written first and run on HEAD before the rule exists; its red log and the green run
  of the change both land under `evidence/`, per task.
- The rule applied to its own set: the first whole-suite run of this change carried
  `set unpriced: 607 of 607 case(s) carry no figure`, and the run that followed carried
  `set priced: 607 case(s) at 7 worker(s) — projection 940.57 s, ceiling 1800 s` — under the gate's own 1800 s step
  bound, which is what makes the gate's whole-set leg payable at all (`evidence/projection-line.md`).
