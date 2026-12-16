# Gate waiver attribution — the one red case of run 2351719

Gate line (`evidence/gate.log:1677`): `tests=13 failures=0 errors=1 … — failing: tools/check-openspec-hygiene.sh`.

The step's whole red is one line — `evidence/gate.log:1666`:

```
::error file=openspec/changes/fix-the-compiled-step-is-the-command-its-path-asks/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — nothing in the tree says which item this change answers, …
```

## That path is another change's open directory; this change does not touch it

- It answers item #945, not this item: its `.openspec.yaml` carries `x-issue: 945`, `created: 2026-12-15`.
- It is untracked and gitignored in this worktree — `.gitignore:82` is `openspec/changes/*/`
  (`git check-ignore -v` attributes the file to it). `git status --porcelain` in the change root lists the
  whole delta of this item: ` M app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelPoi.kt`
  and `?? openspec/changes/archive/2026-12-16-fix-poi-unnamed-label-constant/` — nothing else.
- Its directory mtime (2026-12-15 18:30) and file mtime (2026-12-15 18:30:12) predate this change
  (created 2026-12-16) and the run's base measurement (2026-12-16T08:36:00Z) — the cause of the red was in
  the tree before this item's work began.
- Mechanism, read from the script not re-run: `tools/check-openspec-hygiene.sh:134` reads the field with
  `sed -n 's/^x-issue:[[:space:]]*//p'` — a line-initial `x-issue:`. That file is JSON, so `"x-issue": 945`
  never matches, `created:` never matches either, and `:144` emits the error. Nothing this change writes is
  read on that path; this change's own `.openspec.yaml` carries line-initial `x-issue: 1204` and raises no
  error (the gate's `::error` count for the step is exactly 1 — `gate.log` in the item directory carries one
  `::error`, the line above).

## Red before this work, red after it

- Before: `.pi/issue-loop/base-red.log`, the run's own base measurement of this step —
  `# 2026-12-16T08:36:00Z — tools/check-openspec-hygiene.sh on 7fd14f4b6c4d, gate exit 1`. The step was red
  on the base the item descends from, before any of this work. It quoted the *project* tree's other open
  changes, which is why the gate refused the automatic line-pairing and printed
  `LOOP-GATE-BASERED-UNNAMED:tools/check-openspec-hygiene.sh … so its red stays with the item`
  (`evidence/gate.log:1673`) — the unpairable line is the file attributed above, not a path of this change.
- After: `evidence/tools_check-openspec-hygiene.sh.xml` — `errors="1"`, `run="2351719"` — identical to the
  copy in `.pi/issue-loop/items/1204/` (`cmp` clean for all six gate XMLs).

Waived clause for the run: the sole `::error` of `tools/check-openspec-hygiene.sh`, raised on a directory
this change does not edit and that predates this work.
