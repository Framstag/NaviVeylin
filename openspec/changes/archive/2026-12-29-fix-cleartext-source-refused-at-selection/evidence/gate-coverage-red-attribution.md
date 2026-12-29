# Gate red attributed: `bash tools/check-gate-coverage.sh`

Phase F of item #1795 (tail worker, 2026-12-29). The gate was run once by the gate child; it is
never re-run here. Its line, quoted verbatim from
`.pi/issue-loop/items/1795/worker-tail-report-gate-output.txt`:

```
LOOP-GATE: tests=67 failures=0 errors=1 (bash tools/check-gate-coverage.sh 13s, ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 542s, ./gradlew :app:assembleMobileDebug --no-build-cache 18s, tools/check-compose-sandbox-rule.sh 3s, tools/tests/check-compose-sandbox-rule-selftest.sh 0s, bash tools/gen-feature-list.sh --check-classification 12s, tools/check-doc-values.sh 1s, tools/tests/check-doc-values-selftest.sh 0s, tools/check-doc-routes.sh 2s, tools/tests/check-doc-routes-selftest.sh 19s, tools/mutate.sh --mutations tools/tests/check-doc-routes-mutations.json --list 0s, tools/check-rule-routes.sh 11s, tools/tests/check-rule-routes-selftest.sh 14s, tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list 0s, tools/check-todo-references.sh 5s, tools/check-openspec-hygiene.sh 2s, tools/tests/check-openspec-hygiene-selftest.sh 2s) — failing: bash tools/check-gate-coverage.sh
```

The failing step's own output, read from the same file:

```
gate: bash tools/check-gate-coverage.sh
LOOP-GATE-COVERAGE-UNNAMED: .one-case.out
LOOP-GATE-COVERAGE-UNNAMED: .one-case2.out
LOOP-GATE-COVERAGE-UNNAMED: .s44.txt
LOOP-GATE-COVERAGE-UNNAMED: .s48.txt
LOOP-GATE-COVERAGE-UNNAMED: .s4888.txt
LOOP-GATE-COVERAGE-UNNAMED: .s88.txt
LOOP-GATE-COVERAGE-UNNAMED: .shard-run-1.out
```

## Why the red is not this change's

`tools/check-gate-coverage.sh` is a census: every path in `git ls-files` must be named by a gate
glob from `tools/loop/loop.conf` or allowlisted in `tools/gate-coverage-allow.txt`. The seven
flagged paths are stray dotfiles at the repository root. Proof they were red before this work and
stay red after it:

1. **Tracked at the run's base.** `git ls-tree --name-only 3a54da2c9 -- .one-case.out .one-case2.out
   .s44.txt .s48.txt .s4888.txt .s88.txt .shard-run-1.out` prints all seven. They were added by
   `ac68daadd` ("loop: a bound ends an item as a cut whose successor continues on its branch
   (#1759) (#1769)") — an earlier loop change, long before item #1795.
2. **Untouched by this delta.** `git diff --stat 3a54da2c9..b4c66e468 -- <the seven paths>` is
   empty. The delta (`git show --stat b4c66e468`) touches only
   `app/src/main/java/.../{HttpUrlFetcher,MapSourceRegistry,MapManagerViewModel,RepositoryFetcher}.kt`,
   two `strings.xml`, two test files, and this change's evidence XMLs — no dotfile, no `tools/`
   path, so neither `loop.conf`'s glob table nor `gate-coverage-allow.txt` moved either. The census
   at base and the census at head differ in no input.
3. **The gate itself confirmed the scope.** Its `LOOP-GATE-COVERAGE-UNNAMED` list on head
   `b4c66e468` contains exactly those seven pre-existing dotfiles and nothing the change added;
   every other gate step passed (`tests=67 failures=0`).

So the red case the change answers for — the cleartext source-selection refusal — is green in the
gate's tallies, and the failing step measures a repository-hygiene census over files this change
never touched. The step is waived, not repaired: a write outside `evidence/` after the gate would
be a tree the gate never measured.

Recorded for the run:

```
LOOP-GATE-WAIVED: bash tools/check-gate-coverage.sh — LOOP-GATE-COVERAGE-UNNAMED on seven root dotfiles (.one-case.out .one-case2.out .s44.txt .s48.txt .s4888.txt .s88.txt .shard-run-1.out) tracked at base 3a54da2c9 since ac68daadd and untouched by this delta; proof in this file
LOOP-GATE-WAIVED-SUITE: bash tools/check-gate-coverage.sh
```
