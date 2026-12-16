# Gate red attribution — `tools/check-openspec-hygiene.sh` (issue #1141, tail, phase F)

## The gate line (from `evidence/gate.log`, line 828; identical copy in the item directory, md5 `09ca634de6c25780ba8215be2980cfb0`)

`tests=1026 failures=0 errors=1 (… 25 steps …) — failing: tools/check-openspec-hygiene.sh`

## The failing step's output (from `evidence/gate.log`, lines 335–341)

```
gate: tools/check-openspec-hygiene.sh
::error file=openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name …
::error file=openspec/changes/fix-the-spend-joins-the-outcome/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name …
::error file=openspec/changes/fix-the-yield-line-prices-a-landing/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name …
Written before the field was required (created before 2026-11-19), reported rather than refused: openspec/changes/settings-taxonomy-and-surface=2026-11-14.
Every capability spec states its Purpose. Shipped spec requirements over the 500-character bound: 289 (baseline 289).
```

Exactly three `::error` lines exist in the whole log. All three name `.openspec.yaml` files of **three other
changes**. This change — `fix-the-kept-patch-assertions-are-falsified`, archived as
`openspec/changes/archive/2026-12-16-fix-the-kept-patch-assertions-are-falsified/` — is not among them, and neither
is any path it edits.

## Why the step was red before this work and stays red after it

1. **This change's whole diff against the base is two tracked files.** `git diff --name-only
   49b9e8fa34cad1c7d21a275292d0a6847b738977` in the change root prints exactly:
   `openspec/specs/agent-issue-loop/spec.md` and `tools/loop/tests/loop-mutations.sh` (2 files; gate.log:5 records
   the same diff as `diff=65a3e9b4a092b91e`). The check script `tools/check-openspec-hygiene.sh` is not among them,
   and none of the three failing `.openspec.yaml` paths is among them.
2. **The three failing paths are gitignored untracked open deltas of other items.** `.gitignore:82` is
   `openspec/changes/*/`; `git check-ignore -v openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks/.openspec.yaml`
   returns that rule. They belong to no diff, and this item never wrote them — the item's only writes are its own
   change directory and the two diff files above.
3. **The content predates this run's work.** `openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks/.openspec.yaml`
   carries `"created": "2026-12-15"` — before the base commit `49b9e8fa` (2026-12-16T13:16:57+01:00) and before this
   item's own red proofs (2026-12-16T14:49:58Z). The check refuses a change created after 2026-11-19 that carries no
   `x-issue:` — a condition that exists with or without this change.
4. **The step's verdict is independent of this change.** Its inputs (the three files) and its script are byte-identical
   with and without this change, so the step was red before this work and stays red after it: the red belongs to other
   changes' open deltas, not to this change's paths.
5. **At tail time** `fix-the-spend-joins-the-outcome` and `fix-the-yield-line-prices-a-landing` are no longer present
   in the worktree — a later writer outside this item removed them; this item wrote nothing there.
   `gate.log:337-338` remains their record.

## Result copies

- `evidence/gate.log` — the step list, the failing step's output and the tally (identical to the item's copy).
- `evidence/tools_check-openspec-hygiene.sh.xml` — the failing step's JUnit result:
  `tests="0" failures="0" errors="1" run="4086538"` (md5 `d6ae875878be2225fea3da6649aadcf4`, identical in the
  change root's `app/build/test-results/loop-gate/` and the item directory).

The clause is recorded as `LOOP-GATE-WAIVED` in the worker tail's report; the suite it names is
`LOOP-GATE-WAIVED-SUITE: tools/check-openspec-hygiene.sh`.
