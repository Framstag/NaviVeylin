# Evidence — a plain-string `questions` array is refused, not counted

Every file here was produced by a command run from the repository root of this change
(`.pi/worktrees/loop`).

## `question-shape-probe.sh`

Copies `tools/issues` into a scratch tree and runs `create#aTierBWithStringQuestionsIsRefused` through
`tools/issues/tests/issue-tooling-selftest.sh`. With `--engine base` it restores `tools/issues/create.sh` from the
base commit `79efe07befab6c263530788d8c5c5c748fdef86f`; with `--engine tree` it runs the tree's own engine.

## `red-on-HEAD.xml`

```
bash evidence/question-shape-probe.sh --root . --engine base --out evidence/red-on-HEAD.xml
```

exit `1`: `PROBE engine=base case=create#aTierBWithStringQuestionsIsRefused tests=1 failures=1 timestamp=2026-12-18T12:36:28Z`.
The base engine files the plain-string questions with `0 recorded decision(s)` instead of refusing with exit 3.

## `after-change.xml`

The same probe with `--engine tree`:

```
bash evidence/question-shape-probe.sh --root . --engine tree --out evidence/after-change.xml
```

exit `0`: `PROBE engine=tree case=create#aTierBWithStringQuestionsIsRefused tests=1 failures=0 timestamp=2026-12-18T12:36:29Z`.

## Structural checks on the tree

- `bash tools/check-rule-routes.sh` → `every glob matches the tree and all 693 named rule(s) are reached`, exit 0.
- `bash tools/tests/check-rule-routes-selftest.sh` → `all 14 cases passed`, exit 0.
- `bash tools/check-doc-routes.sh` → `all 363 section references resolve, all 8 skill references resolve`, exit 0.
- `bash tools/check-case-names.sh` → `CASE-NAMES: ok`, exit 0.
- `bash tools/check-change-readiness.sh openspec/changes/fix-questions-array-shape` → `LOOP-CHANGE-READY: ok`, exit 0.
- `bash tools/loop/evidence-check.sh openspec/changes/fix-questions-array-shape --root .` → `evidence-check: PASS`.
