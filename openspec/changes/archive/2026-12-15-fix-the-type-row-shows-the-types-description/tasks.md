# Tasks — the type row shows the type's description

## 1. The four cases, and their red-on-HEAD run

- [x] 1.1 `DetailsResolverTest.typeRowShowsTheTypeDescription` and
  `DetailsResolverTest.typeRowKeepsTheIdentifierWhenTheTypeCarriesNoDescription`, with a `typedDescription`
  helper beside `objectDescription` that builds the seventh `ObjectDescription` constructor with a type
  description.
  Verify: `./gradlew :core:testDebugUnitTest --tests '*DetailsResolverTest*' -PforceTests --no-build-cache` on
  the unfixed tree → tests=38 failures=1 (2026-12-15T01:16:21.372Z, `evidence/red-core-DetailsResolverTest.xml`),
  the failing case being `typeRowShowsTheTypeDescription`; the fallback case is green there by construction.
- [x] 1.2 `LocationDetailsDialogComposeTest.typeRowShowsTheTypeDescriptionNotItsIdentifier` — the row's label is
  `Type:`, its value `Hotel`, and `tourism_hotel` is absent.
  Verify: `./gradlew :app:testMobileDebugUnitTest --tests '*LocationDetailsDialogComposeTest*' -PforceTests
  --no-build-cache` on the unfixed tree → tests=26 failures=1 (2026-12-15T01:16:55.726Z,
  `evidence/red-app-LocationDetailsDialogComposeTest.xml`).
- [x] 1.3 `DetailsScreenTest.theTypeRowShowsTheTypeDescriptionRatherThanTheIdentifier` — `buildAttributeList`
  builds the row with the description as its text.
  Verify: `./gradlew :auto:testDebugUnitTest --tests '*DetailsScreenTest*' -PforceTests --no-build-cache` on the
  unfixed tree → tests=34 failures=1 (2026-12-15T01:15:49.526Z, `evidence/red-auto-DetailsScreenTest.xml`).

## 2. The substitution in the shared resolver

- [x] 2.1 `DetailsResolver.filterDisplayEntries` maps each kept entry through a `shownValue(input)` that answers
  `input.description.objectTypeDescription` for the `General/Type` row when it is non-blank and the entry's own
  value otherwise, and copies the entry when the value changed (the native entry is never mutated).
  Verify: `./gradlew :core:testDebugUnitTest --tests '*DetailsResolverTest*' -PforceTests --no-build-cache` →
  tests=38 failures=0 (2026-12-15T01:19:07.778Z, `evidence/green-core-DetailsResolverTest.xml`), the case task 1.1
  recorded red.

## 3. Revert-check — the substitution is what makes the case pass

- [x] 3.1 One mutation: force `shownValue`'s `General/Type` condition false so the row keeps the identifier.
  Verify: `:core:testDebugUnitTest --tests '*DetailsResolverTest*'` → tests=38 failures=1, the failing case
  `typeRowShowsTheTypeDescription` (2026-12-15T01:18:50.865Z,
  `evidence/revert-core-DetailsResolverTest.xml`); the production file restored byte-for-byte and the same command
  forced again → tests=38 failures=0.

## 4. Both surfaces on the substituted value

- [x] 4.1 The phone dialog renders the description under its localized label, and the car's row list carries the
  same value, because both read `DetailsResolver.filterDisplayEntries`.
  Verify: `:app:testMobileDebugUnitTest --tests '*LocationDetailsDialogComposeTest*' -PforceTests
  --no-build-cache` → tests=26 failures=0 (2026-12-15T01:19:50.686Z,
  `evidence/green-app-LocationDetailsDialogComposeTest.xml`); `:auto:testDebugUnitTest --tests '*DetailsScreenTest*'
  -PforceTests --no-build-cache` → tests=34 failures=0 (2026-12-15T01:19:22.187Z,
  `evidence/green-auto-DetailsScreenTest.xml`).

## 5. The guideline rule

- [x] 5.1 `guidelines/UIPhone.md` §5 gains the row rule: the `Type` row's value is the object type's description, the
  entry's own value when the type carries none, and the substitution is made once in the shared resolver because
  both surfaces render that list.
  Verify: `tools/look.sh --section '^## 5\. Phone details dialog structure' --path guidelines/UIPhone.md` prints the
  rule under that heading — the id `LOOP-ROUTE: guidelines/UIPhone.md §5` resolves against it (task 6.1's check).

## 6. Evidence, classification and archive

- [x] 6.1 The four XMLs this file quotes are copied into `evidence/`, and
  `bash tools/loop/evidence-check.sh openspec/changes/fix-the-type-row-shows-the-types-description --root .` passes.
  Verify: `evidence-check: PASS` with C1–C6 `ok`.
- [x] 6.2 Classification: the delta's only capability is `enhanced-details-sheet`, already carried by
  `tools/feature-list/specs.json:70` (`area: object-info`, `userVisible: true`, `surfaces: ["phone"]`), so the change
  introduces no unclassified id and writes no row.
  Verify: `grep -n 'enhanced-details-sheet' tools/feature-list/specs.json` answers that line and nothing new is
  missing.
- [x] 6.3 The change is archived with its delta (`openspec archive --yes`), and the project's gate runs once.
  Verify: the archived directory exists under `openspec/changes/archive/`, and the gate log ends with a
  `LOOP-GATE:` line whose tally this change's report quotes.
