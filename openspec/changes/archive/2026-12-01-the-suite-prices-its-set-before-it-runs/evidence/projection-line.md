# The rule applied to its own set

The suite's first run of this change (2026-12-01, this worktree, 607 cases at pool 8) had no figure for any case, so it
ran and said so:

    loop-selftest: set unpriced: 607 of 607 case(s) carry no figure — running 0.00 s of measured cases, ceiling 1800 s

That run measured every case it ran and left one row per case in `.pi/tmp/selftest-costs.tsv`. The run that followed
read those rows back and priced the same selection before its first case's process group existed:

    loop-selftest: set priced: 607 case(s) at 7 worker(s) — projection 940.57 s, ceiling 1800 s

The 2026-12-01 baseline the bound is read against (597 cases, 16 vCPU under load 45-50) was an elapsed sum of 22 138 s,
which is 883 s of wall on a quiet host; this tree's own set projects 940.57 s at seven workers and fits the gate's
1800 s step bound, which is why the gate may run it. The two whole-suite runs of this change:

- `suite-run-1.log` — 606 of 607 cases passed, 892.15 s; the one red was `driver#aCeilingTheSuiteFitsInsideChangesNothing`,
  which asserted that no file at all is left under the suite's scratch root and now finds the cost record there
  (`green-aCeilingTheSuiteFitsInsideChangesNothing.log` is that case green after the realignment).
- `suite-run-2.log` — the whole set after that realignment, whose first line is the priced projection quoted above.
