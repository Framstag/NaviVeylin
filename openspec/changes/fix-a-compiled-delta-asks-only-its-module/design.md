# Design — a compiled delta asks only its module

## Root cause

One mechanism: the compiled step's profile row names no module scope beyond `app/src/automotive/*`. `loop.conf`'s
`LOOP_GATE_COMPILED_CMD` (`tools/loop/loop.conf:1235`) falls through every other compiled path to the `*` pair's
whole-repository `./gradlew test ...`, and `owe_compiled` (`tools/loop/gate.sh:373-396`) selects each path's first
pair without a rule for a delta that matches more than one pair. A package move under one module therefore pays the
whole unit suite.

## The single fix

1. **Profile mapping** (`tools/loop/loop.conf`): write `LOOP_GATE_COMPILED_CMD` as per-module pairs before the `*`
   fallback, in the profile's order:
   - `architecture/src/*|./gradlew :architecture:test -PforceTests --no-build-cache`
   - `auto/src/*|./gradlew :auto:testDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache`
   - `core/src/*|./gradlew :core:testDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache`
   - `app/src/automotive/*|./gradlew :app:testAutomotiveDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache`
   - `app/src/*|./gradlew :app:testMobileDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache`
   - `*|./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`
   The `*` row stays last as the fallback for every path a module glob does not claim (build files, native inputs,
   other modules) so nothing is silently ungated.
2. **Span fallback** (`tools/loop/gate.sh`): `owe_compiled` records which distinct pairs the delta's compiled paths
   match. One pair owes that pair's command (through `compiled_pair`, keeping `{base}` substitution and the existing
   #945 mutation record meaningful); more than one pair owes only the last pair's command, the profile's whole-tree
   fallback. The pre-flight (`every`) still owes every pair once each.

## Blast radius

| File | Change |
|---|---|
| `tools/loop/gate.sh` | `owe_compiled` span fallback and the comment describing narrow pairs + fallback |
| `tools/loop/loop.conf` | per-module pairs above the `*` fallback, comments updated |
| `tools/loop/tests/cases/gate.sh` | two cases; `loop_shell_cases()` rows |
| `tools/loop/tests/loop-case-index.sh` | two dispatch arms |
| `tools/loop/tests/loop-mutations.sh` | record `1313.1` disabling the span fallback |
| `tools/loop/layout.tsv` | gate.sh bound/note after the edit |
| `guidelines/BuildEvidence.md` §4b | the project mapping and span rule |
| `openspec/specs/agent-issue-loop/spec.md` | the added requirement + two scenarios |

Nothing here compiles: the delta is shell, profile and prose, so `bash -n` and the structural checks stand in for a
build (`tasks.md` 4.1).

## Alternatives the evidence eliminated

- **Keep only the #945 flavour pair.** It leaves a package move under `app/src/main` or `auto/src` paying the whole
  suite — the measured symptom of issue #1313 — so it is not a fix.
- **Add module pairs without the span fallback.** A delta touching two modules would then owe two separate Gradle
  invocations, not the whole command the issue requires; the acceptance scenario names the whole command for a
  two-module delta. The fallback rule closes that at the engine, where pair selection already lives.
- **One `--tests` row per feature package.** It multiplies profile rows and guesses a test filter per path; the issue
  cites module/task-scoped runs (`:architecture:test`, `:auto:testDebugUnitTest -PjvmTestsOnly`) as the verified
  narrowing, and the pipeline remains the floor that catches what a narrowed run missed. Module scope is the
  smallest mapping that answers the symptom without that guess.

## Rollback

Replace `LOOP_GATE_COMPILED_CMD` with the single whole-repository command and restore the old
`owe_compiled` arm from `git show 220f852b7f8ea8d55a06ba5c840f15f0edeb7872:tools/loop/gate.sh`. The two new cases
fail loudly rather than passing vacuously, because they assert on the narrowed rows and the fallback's whole command.
