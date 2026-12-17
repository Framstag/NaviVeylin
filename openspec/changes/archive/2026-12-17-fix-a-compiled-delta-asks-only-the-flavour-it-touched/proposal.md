# A compiled delta asks only the flavour its own tree owns

## Why

`tools/loop/gate.sh` reads the profile's build step as **one command for the whole repository**: `LOOP_GATE_COMPILED_CMD`
is appended once when any path matches `LOOP_GATE_COMPILED_PATTERNS` (`tools/loop/gate.sh:382-386` at the run's base), and
no second value of the profile is consulted for the paths that do not. So a delta whose only compiled path is one
flavour's own source set owes the build of every flavour, and pays it again on every gate round. Measured 2026-11-16 on
`c3545cfc`: 423 s in the base-red pre-flight and 515 s, 567 s, 663 s and 1 800 s (its bound, overrun) in the item gates of
run `2026-11-15T19:32:41Z` (issue #945).

The mechanism is one value and one line, not two: the gate's granularity stops at "compiled or not", because the profile
cannot say `app/src/automotive/*|./gradlew :app:testAutomotiveDebugUnitTest` the way `LOOP_GATE_SUITES` already says
`tools/loop/*|bash tools/loop/tests/loop-mutations.sh --check` (`tools/loop/gate.sh:330`, `tools/loop/loop.conf:1279`).
`owe_pairs` reads pairs; the compiled step does not.

The **configuration** side of the item — `org.gradle.configuration-cache` in `gradle.properties` — is not this change and
is not a second mechanism for this symptom: it shortens the same whole-repository build without changing which steps a
delta owes, and it is the build's owner (`guidelines/BuildEvidence.md` §4b, where the build JVM and its daemon criteria
live). This change makes the granularity expressible and writes one real scoping into the profile; a later item can
measure the cache on top of it.

### Red test

`gate#aCompiledPathAsksTheCommandItsTreeOwns` — a fixture profile whose compiled step is written as two pairs (one
flavour's source set, then `*`), and a delta whose only compiled path is under that source set. On HEAD the plan names
the `*` pair's whole-repository command where the case demands the flavour's task, and the case fails; after the change
it names the flavour's task alone. The recorded falsification is mutation `945.1`, both halves in
`evidence/red-case.md`.

### Owning capability and guideline

- Capability: `agent-issue-loop` (new requirement, `specs/agent-issue-loop/spec.md`).
- Guideline: `guidelines/BuildEvidence.md` §4b "Which flavors and suites a run must cover" — the section that names
  `LOOP_GATE_COMPILED_CMD` and the flavour question.

LOOP-ROUTE: guidelines/BuildEvidence.md §4b

### Surface

`./tools/look.sh 'LOOP_GATE_COMPILED'` → 157 matches in 58 files at the base: engine `tools/loop/gate.sh` (4),
`tools/loop/lib.sh` (2), profile `tools/loop/loop.conf` (3), cases `tools/loop/tests/cases/gate.sh` (66),
`tools/loop/tests/loop-cases.sh` (2), mutations `tools/loop/tests/loop-mutations.sh` (2),
`tools/loop/tests/cases/measure.sh` (4), `tools/loop/tests/cases/report.sh` (1), spec
`openspec/specs/agent-issue-loop/spec.md` (2), guideline `guidelines/BuildEvidence.md` (2).

surface: 2 cases added, 3 rewritten, 0 fixtures realigned — ./tools/look.sh 'LOOP_GATE_COMPILED'

The three rewritten cases are the ones that compare the plan against the profile's compiled value
(`tools/loop/tests/cases/gate.sh:1375`, `:1405`, `:1825`): each now takes the last pair's command out of that value
rather than the value whole, so `assert_contains` and `assert_not_contains` still name a command. Nothing else needed a
fixture: the shape is read off the value itself, so a fixture that writes `compiled-gate` or `""` keeps meaning what it
meant.

## What Changes

1. `tools/loop/gate.sh` — `LOOP_GATE_COMPILED_CMD` may be written as a `;`-separated list of `<glob>|<command>` pairs, the
   way `LOOP_GATE_SUITES` is, and then a compiled path owes **the first pair whose glob matches**, once per distinct
   command. A value that carries no `|` keeps today's meaning: one command owed by every path the compiled patterns
   match. The shape is read off the value, so no fixture that writes the key needs to know about the second shape.
2. `tools/loop/gate.sh` — the pre-flight (`--base-red`) owes **every** command the value names, once each, the way it
   already owes every `first` and `suite` pair (`tools/loop/gate.sh:376-379`). A record keyed by the whole-repository
   command would never be subtracted from an item gate that ran a flavour's task, so that task's red would be charged
   to the item.
3. `tools/loop/loop.conf` — one real scoping for this tree: a delta whose only compiled path is under
   `app/src/automotive/` asks `:app:testAutomotiveDebugUnitTest` alone; every other compiled path asks the
   whole-repository command, unchanged, as the last `*` pair.
4. `tools/loop/lib.sh` — `gate_check_programs` strips the glob from the value the way it already strips it from the two
   suite lists, so a child's hand-run `./gradlew :app:testAutomotiveDebugUnitTest …` is still priced as a gate program
   (issue #882).
5. One case added for the delta plan and one for the pre-flight, one mutation record, and the guideline section that owns
   the rule (`guidelines/BuildEvidence.md` §4b).
