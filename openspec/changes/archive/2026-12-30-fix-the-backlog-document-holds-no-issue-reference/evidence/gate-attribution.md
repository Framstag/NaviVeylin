# Gate red attribution — `bash tools/check-gate-coverage.sh` (waived, not blocked)

Phase F step 2: the one gate run this item is allowed reported `errors=1`. The failing step is attributed here
against what the tree holds, without re-running it.

## The gate line (the one run)

`tests=67 failures=0 errors=1 (bash tools/check-gate-coverage.sh 19s, bash tools/gen-feature-list.sh --check-classification 10s, tools/check-doc-values.sh 0s, tools/tests/check-doc-values-selftest.sh 1s, tools/check-doc-routes.sh 3s, tools/tests/check-doc-routes-selftest.sh 22s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 1s, tools/check-rule-routes.sh 12s, tools/tests/check-rule-routes-selftest.sh 15s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 1s, tools/check-todo-references.sh 4s, tools/check-openspec-hygiene.sh 3s, tools/tests/check-openspec-hygiene-selftest.sh 2s) — failing: bash tools/check-gate-coverage.sh`

— recorded in `gate.log:175` of this directory.

## The failing step's own output (from this directory's `gate.log`, lines 9–31)

```
LOOP-GATE-COVERAGE-UNNAMED: .one-case.out
LOOP-GATE-COVERAGE-UNNAMED: .one-case2.out
LOOP-GATE-COVERAGE-UNNAMED: .s44.txt
LOOP-GATE-COVERAGE-UNNAMED: .s48.txt
LOOP-GATE-COVERAGE-UNNAMED: .s4888.txt
LOOP-GATE-COVERAGE-UNNAMED: .s88.txt
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-1.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-2.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-3.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-3c.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-48.out
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-88.out
LOOP-GATE-COVERAGE-UNNAMED: .shard3-declared.txt
LOOP-GATE-COVERAGE-UNNAMED: .shard3-list.txt
LOOP-GATE-COVERAGE-UNNAMED: .shard3-passed.txt
LOOP-GATE-COVERAGE-UNNAMED: tools/check-device-attached.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/check-gate-coverage.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/check-store-metadata.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/gate-coverage-allow.txt
LOOP-GATE-COVERAGE-UNNAMED: tools/gen-layout-table.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/store/link-play-graphics.sh
LOOP-GATE-COVERAGE-UNNAMED: tools/store/publish-automotive-screenshots.sh
LOOP-GATE-COVERAGE: tracked=19568 named=19366 allowlisted=180 unnamed=22
exit=1
```

15 dot-temp files + 7 `tools/**` paths = 22.

## Why this change does not touch the failing cases

- The change's whole diff is `guidelines/Backlog.md` and `guidelines/Backlog.why.md` (plus this untracked-until-the-run
  archive directory, which `git ls-files` — the census's tracked set — does not count). Recorded in the gate child's
  own status block and re-confirmed by a read-only `git status --porcelain` in the change root by the tail:
  ` M guidelines/Backlog.md` / ` M guidelines/Backlog.why.md` / `?? openspec/changes/archive/2026-12-30-fix-the-backlog-document-holds-no-issue-reference/`.
- None of the 22 unnamed paths is one of the two edited files: the case set and the diff are disjoint.
- The census reads only `tools/loop/loop.conf`'s literal assignment lines and `tools/gate-coverage-allow.txt`, without
  executing either (`tools/check-gate-coverage.sh`, header lines 13–20); the change edits neither. Content edits of two
  guideline documents cannot change any other tracked path's `named` status, and the change adds no tracked file — so
  the 22 unnamed paths were unnamed with or without this change.

## Red before this work, red after it

- **Before:** the same step was already red at the prior attempt's base, head `2a309685e0125b7b6708fc2aaf651ac4ad2247ef`
  (recorded in the item's `events.jsonl.gate-runs`): `tests=67 failures=0 errors=1 (bash tools/check-gate-coverage.sh 13s, …)
  — failing: bash tools/check-gate-coverage.sh`. Verbatim line kept beside this file as `gate-red-before-this-work.log`.
- **After:** this run's one gate, taken on the completed change, fails on exactly that step — `gate.log:175` above.

## The waived clause

- `LOOP-GATE-WAIVED`: bash tools/check-gate-coverage.sh is red on 22 unnamed tracked paths (15 dot-temp files and 7
  tools/** scripts), none of them in this change's diff — the whole diff is guidelines/Backlog.md and
  guidelines/Backlog.why.md, the census reads only tools/loop/loop.conf and tools/gate-coverage-allow.txt, which this
  change edits not — and the same step was already red at the prior attempt's base 2a309685, so the red was outside this
  change's paths before this work and stays outside them after it.
- `LOOP-GATE-WAIVED-SUITE`: bash tools/check-gate-coverage.sh
