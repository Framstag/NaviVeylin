# Design — a compiled delta asks only the flavour its own tree owns

## Root cause

One mechanism: the gate has exactly one compiled command to name. `tools/loop/gate.sh:382-386` (at the run's base) reads
`LOOP_GATE_COMPILED_CMD` and appends it, whole, as soon as one path matches `LOOP_GATE_COMPILED_PATTERNS`. The profile's
other two step lists are pair lists — `owe_pairs` (`tools/loop/gate.sh:330`) reads `<glob>|<command>` for
`LOOP_GATE_FIRST_STEPS` and `LOOP_GATE_SUITES` (`tools/loop/loop.conf:1279`) — and the compiled step is the one that is
not. So the granularity of the whole gate stops at "compiled or not", and a delta whose only compiled path is
`app/src/automotive/AndroidManifest.xml` owes the build of both flavours.

## The single fix

One value, two shapes, and one helper that answers *which command a compiled path owes*:

- `compiled_is_pair_list()` — the shape is read off the value itself: a `|` in it means `<glob>|<command>` pairs, and
  the absence means the one command it always was. No second key, so a fixture that writes `LOOP_GATE_COMPILED_CMD`
  (`=compiled-gate`, `=""`, `="./gradlew test"`) keeps meaning exactly what it meant.
- `compiled_pair()` — the first pair whose glob matches the path, `{base}` substituted identically to `owe_pairs`.
- `owe_compiled()` — that command once per distinct command; with an `every` argument it appends every command the value
  names, once each, which is what the pre-flight needs.

The shape is detected rather than declared because a declared shape is a trap: every existing and future fixture that
copies this profile and overrides `LOOP_GATE_COMPILED_CMD` would have to remember to blank a second key, and the ones
that forgot would silently stop proving what they assert.

## Blast radius

| File | Change |
|---|---|
| `tools/loop/gate.sh` | `compiled_is_pair_list`, `compiled_pair`, `owe_compiled`, the base-red arm and the delta arm, plus the header comment describing the key |
| `tools/loop/loop.conf` | the value becomes a pair list with one real scoping for this tree, and the prose at the key |
| `tools/loop/lib.sh` | `gate_check_programs` strips the glob from the value, so a hand-run flavour task is still priced as the gate's own work (issue #882) |
| `tools/loop/tests/cases/gate.sh` | two cases, their two declaration rows, and three cases realigned to take the last pair's command out of the value |
| `tools/loop/tests/loop-case-index.sh` | the two dispatch arms |
| `tools/loop/tests/loop-mutations.sh` | one record |
| `guidelines/BuildEvidence.md` §4b | one rule: the compiled step may be a pair list, and the profile's order is the priority |
| `openspec/specs/agent-issue-loop/spec.md` | the requirement below, merged by the archive |

Nothing here compiles: the delta is shell, profile and prose, so the structural check of the files it edits stands in
for a build (`tasks.md` 4.1).

## Alternatives the evidence eliminated

- **`org.gradle.configuration-cache` in `gradle.properties`.** It shortens the same whole-repository build and leaves
  the number of owed steps untouched: a delta in one source set still asks both flavours. It is also a different
  owner — the build's, whose criteria live in `guidelines/BuildEvidence.md` §4b — and measuring it needs two full gates.
  It is not a mechanism for this symptom, so it is not an option here.
- **A second profile key (`LOOP_GATE_COMPILED_STEPS`).** Written first and withdrawn: a copied profile carries it too, so
  every fixture that overrides `LOOP_GATE_COMPILED_CMD` to prove something would have had to blank the new key as well,
  and the ones that forgot would go on passing while proving nothing.
- **Scoping by module (`:core:test`, `:app:test`).** It buys more seconds than the flavour scoping, but
  `core/src/main` is compiled into both apps, and the gate packages only the mobile variant
  (`LOOP_GATE_PACKAGE_CMD`, `tools/loop/loop.conf:1200`), so a delta in `core` could turn the automotive app red without
  the gate noticing. The flavour split has no such hole: `app/src/automotive` belongs to one variant only.
- **Dropping `--no-build-cache`.** Refused outright: that flag is what makes the step a fresh measurement, and the
  configuration cache is orthogonal to it.

## Rollback

Replace the value at `LOOP_GATE_COMPILED_CMD` with the single whole-repository command. The engine then takes the branch
it took before this change; the two new cases fail loudly rather than passing vacuously, because each one asserts on a
pair the profile must carry.
