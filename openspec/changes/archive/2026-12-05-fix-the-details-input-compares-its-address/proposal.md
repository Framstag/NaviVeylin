# Proposal — the details input compares its resolved address by content

## Why

`kotlin:S6218` ("Data classes with array fields should override `equals` and `hashCode`") holds **1 open finding**
at MEDIUM reliability in `core/src/main/java/com/naviveylin/core/details/DetailsInput.kt`, the input model the
phone details sheet and the Android Auto details screen both resolve address, area and title from.

**Root cause, one sentence:** `DetailsInput` is a data class whose `resolvedAddress` field is an `Array<String>?`
(`DetailsInput.kt:25`), and the compiler-generated `equals`/`hashCode` it therefore carries compare an array field
by *reference*, so two inputs carrying the same reverse-looked-up address are two values — the deep comparison the
data class promises is not the one it performs.

**The red test, on the base commit.** Two cases in the existing `DetailsResolverTest` (no new file, so the
architecture suite's 869-file figure is untouched), built from the file's own `input(...)` helper with two
*distinct* arrays holding the same entries:

- `DetailsResolverTest.testTheSameResolvedAddressIsOneValue` — the two inputs are equal and hash alike.
- `DetailsResolverTest.testADifferentResolvedAddressIsAnotherValue` — a house number that differs makes them two
  values, so an `equals` that answers "true" for everything does not pass the pair.

Run on the base, before the production change:

```
./gradlew :core:testDebugUnitTest --tests 'com.naviveylin.core.details.DetailsResolverTest' -PforceTests
tests=36 failures=1  evidence/red-on-base.xml  (2026-12-05T04:54:04.828Z)
DetailsResolverTest > testTheSameResolvedAddressIsOneValue FAILED
    java.lang.AssertionError: two inputs holding the same address are equal expected:
      DetailsInput(label=Hotel Central, …, resolvedAddress=[Hauptstraße, 12, Dortmund, 44339])
    but was: DetailsInput(label=Hotel Central, …, resolvedAddress=[Hauptstraße, 12, Dortmund, 44339])
```

The two printed values are byte-identical and unequal: that is the finding's mechanism, not an assertion about
formatting.

Green with the pair, same case set, same command:

```
tests=36 failures=0  evidence/green-on-change.xml  (2026-12-05T04:54:41.245Z)
```

**Owning requirement:** `openspec/specs/auto-destination-details/spec.md`, "Details screen shown before navigation
starts" — the address, area and title it derives are resolved from exactly this input, and the resolver's own tests
(`DetailsResolverTest`) are the file that requirement's scenarios are proved in.

**Guideline:** `guidelines/BuildEvidence.md`, section 7 "Code coverage" is the row `AGENTS.md`'s Documentation Map
routes SonarQube Cloud and code-quality analysis to (the analysis boundary, `sonar-project.properties`,
`.github/workflows/sonar.yml`); it is where the findings this item measures arrive through. It owes no edit —
this diff changes Kotlin source, not what leaves the repository for analysis.

LOOP-ROUTE: guidelines/BuildEvidence.md §7

## What Changes

- `DetailsInput.kt`: `equals` and `hashCode` are overridden (`:32`, `:44`) — the field-by-field comparison the data
  class already implies, with `resolvedAddress` compared by content (`contentEquals`, `contentHashCode`), so the
  rule has nothing left to report for this file.
- No other field or call site moves: the field keeps the `Array<String>?` type the native reverse lookup returns,
  so the model stays the boundary's shape and no construction site copies. `DetailsResolver` reads the array by
  index and is untouched.
- Two cases assert the pair, and the 34 cases the file already held stay green unedited.

`surface: 1 class given the override pair, 0 cases rewritten, 2 cases added, 0 fixtures realigned —
tools/look.sh 'Array<.*>\?' names the 14 files that mention a nullable array and DetailsInput.kt is the only data
class among them, which is why the analysis held one finding; tools/look.sh 'contentEquals' names the comparison
the override adds and its callers.`

## Open decisions

None: one mechanism (the generated pair compares an array by reference), one file, one rule.
