# Gate waiver attribution — the one red step of run 2008024

Gate line (`evidence/gate.log:155`): `tests=67 failures=0 errors=1 … — failing: tools/check-openspec-hygiene.sh`.

The step's whole red is four lines (`evidence/gate.log:142-145`, tally XML
`evidence/tools_check-openspec-hygiene.sh.xml`: `tests="0" failures="0" errors="1" run="2008024"`):

```
::error file=openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks/.openspec.yaml::no 'x-issue:' field …
::error file=openspec/changes/fix-the-spend-joins-the-outcome/.openspec.yaml::no 'x-issue:' field …
::error file=openspec/changes/fix-the-yield-line-prices-a-landing/.openspec.yaml::no 'x-issue:' field …
::error::openspec/changes/fix-a-second-slots-run-has-its-own-lock, openspec/changes/the-next-item-starts-while-the-gate-runs name one issue (#1402) …
```

No line names this change: `fix-an-empty-change-directory-is-no-change` was archived before the gate ran and the
scan reads only open directories (`tools/check-openspec-hygiene.sh:130` skips `archive`).

## Every erroring path is another change's open directory; this delta writes none of them

- `git status --porcelain` in the change root lists this item's whole delta:
  ` M openspec/specs/documentation-ownership/spec.md`,
  ` M tools/check-openspec-hygiene.sh`,
  ` M tools/tests/check-openspec-hygiene-selftest.sh`,
  `?? openspec/changes/archive/2026-12-16-fix-an-empty-change-directory-is-no-change/`.
  None of the four erroring directories is in it.
- Mechanisms, read from the script not re-run:
  - `fix-the-compiled-step-…`: its `.openspec.yaml` is JSON — `{ "schema": "spec-driven", "created": "2026-12-15",
    "x-issue": 945 }` — it answers item **#945**, and `tools/check-openspec-hygiene.sh:142` reads the field with
    `sed -n 's/^x-issue:[[:space:]]*//p'`, a line-initial key, so the quoted key never matches and `:152` emits.
    Same mechanism, same directory, already waived in the archived sibling
    `openspec/changes/archive/2026-12-16-fix-poi-unnamed-label-constant/evidence/gate-waiver-attribution.md`
    earlier the same day, before this item's worktree existed.
  - `fix-the-spend-joins-the-outcome` and `fix-the-yield-line-prices-a-landing`: hold their own files
    (`design.md`, `proposal.md`, `tasks.md`, `specs/`, `evidence/`) and **no `.openspec.yaml` at all** — the field
    is absent, `:152` emits. They are not fileless, so this change's husk skip does not (and must not) skip them.
  - `fix-a-second-slots-run-has-its-own-lock` (`x-issue: 1402`, `created: 2026-12-16`) and
    `the-next-item-starts-while-the-gate-runs` (`x-issue: 1402`, `created: 2026-12-15`) are two open changes of
    item **#1402** claiming one issue; `tools/check-openspec-hygiene.sh:165` refuses exactly that.
- `git diff 49b9e8fa34cad1c7d21a275292d0a6847b738977 -- tools/check-openspec-hygiene.sh` adds two things only:
  the header sentence about husks and the husk-skip block (`:132-138`). The x-issue read (`:141-155`) and the
  duplicate-issue refusal (`:163-167`) are byte-identical to base — nothing this change writes is read on the
  path that produced any of the four errors.

## Red before this work, red after it

- Before: the run's own base measurement of this step on `49b9e8fa34ca` at `2026-12-16T12:48:10Z` **exited 1** —
  `evidence/base-red-measurement.txt` (kept from `.pi/issue-loop/base-red.log:963499-963521`), first error line
  recorded in `evidence/base-red-record.json`. The gate read that record cached
  (`evidence/gate.log:150`, `LOOP-GATE-BASERED-CACHED`) and refused the mechanical subtraction only because the
  step's *first* error line moved (`evidence/gate.log:151`, `LOOP-GATE-BASERED-UNNAMED`): the base's first line
  quoted `openspec/changes/a-known-vulnerability-is-a-row`, a directory in the base measurement's tree that this
  change-root does not carry, while the current first line quotes `fix-the-compiled-step-…`. The pairing is by
  first line, so nothing subtracted — the refusal is bookkeeping, not a verdict on which change owns the red.
- The cause of each current error predates this item's work: `fix-the-compiled-step-…` content is `created
  2026-12-15` (specs dir `2026-12-15 17:28Z`), `the-next-item…` files date `2026-12-15`,
  `fix-the-spend-joins…`/`fix-the-yield-line…` specs date `2026-12-16 13:57Z`/`13:30Z`,
  `fix-a-second-slots…/.openspec.yaml` dates `2026-12-16 17:50Z` — all before this item's first observable work,
  the red test at `2026-12-16T18:11:07Z` (`evidence/red-case.xml`). None was written by this change.
- Stays red after: all four directories remain open changes of other items; this delta neither archives, edits
  nor declares them, and the lines that flag them are base's own. The change's own answer stands beside the red:
  its selftest is `tests="14" failures="0"` (`evidence/tools_tests_check-openspec-hygiene-selftest.sh.xml`,
  `evidence/gate.log:153`), and its red case `artifact-hygiene#anEmptyChangeDirectoryIsSkipped` fails only on
  HEAD (`evidence/red-case.xml`).

The waiver this judgement closes over is recorded in the item's report as `LOOP-GATE-WAIVED`, with
`LOOP-GATE-WAIVED-SUITE: tools/check-openspec-hygiene.sh`.
