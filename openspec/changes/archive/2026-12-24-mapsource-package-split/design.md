# Design — the mapsource package is split into its feature row and its port row

## D1 — The feature row is split into a feature row and a port row

The item's condition is one declared row whose same-package reference graph is a single component of 20 of 20
files (share 1.000 against the `package-blob` bound of 0.85). Three shapes were considered:

- **Raise the bound or add a baseline entry.** Rejected: the `package-blob` row still measures 1.000 on the same
  package; the sensor would keep reporting the row, and the structure check's baseline is shrink-only and
  already refuses stale entries.
- **Move all 20 files to a `port` row.** Rejected: a port holds abstraction only. The parsers and services in the
  package are implementations, not abstractions, so they cannot live under a port row.
- **Keep `com.naviveylin.core.mapsource` as the feature row and declare `com.naviveylin.core.mapsource.port` as a
  port row beside it.** Chosen. The interfaces, the types they speak and the value/result vocabulary move to
  the port row; the parsers and services — the files that give the feature its behaviour — stay where they are.
  The row set goes 57 → 58, one row split in two, matching the pattern of the share and favourites migrations.

Risk: the feature row's own production count must stay at or below `DeclarationRules.ROW_EXTENT_CEILING` (15),
and the `interface is a port` rule refuses any Kotlin interface left under the feature row. The split moves
every interface and ten baseline entries retire.

## D2 — FileVerifier folds into its only consumer, so the feature row lands on the ceiling

Before the split `com.naviveylin.core.mapsource` held 20 production files. Moving the four whole port files and
extracting the port vocabulary from eight parser files leaves the feature row with 15 files only when
`FileVerifier.kt` no longer sits as a separate file. `FileVerifier` is a stateful implementation detail of
`DatabaseDownloader` (its only caller), not a port abstraction, so it joins `DatabaseDownloader.kt`. The feature
row then measures 15 production files — at the ceiling, not over it — and needs no row-extent grant.

## D3 — The eleven baseline grants retire with the move

On the base tree `architecture/baseline.tsv` carries eleven entries owned by `mapsource-package-split`: the
row-extent grant for `core com.naviveylin.core.mapsource` and ten `interface is a port` entries for the files
that declared the interfaces. The split satisfies both rules: the feature row measures 15 (at or below the
ceiling) and the interfaces now live under the `port` row, where the interface rule permits them. The stale-entry
rule would fail the check while any entry remains, so all eleven are deleted and the baseline shrinks 19 → 8.
Its comment block records the deletion and the two new row counts.

## D4 — The split is guarded by its own architecture case

`MapsourceSplitTest#mapsourceSplitRetiresItsBaselineGrant` asserts the properties this migration creates:
`com.naviveylin.core.mapsource.port` is declared with kind `port`, `com.naviveylin.core.mapsource` remains
declared, no `mapsource` entry remains in the baseline, and the feature row's production count is at or below the
15-file ceiling. It fails on the base tree before the row is declared (red XML `tests="1" failures="1"`) and
passes once the declaration and moves are in place (green XML `tests="1" failures="0"`). `StructureReportTest`'s
green figures move rows 57 → 58 and exemptions 19 → 8; the two tests' XMLs are copied into `evidence/`.

## Verification

- Focused architecture run: `./gradlew :architecture:test -PforceTests --no-build-cache` — red before the
  declaration row (`MapsourceSplitTest#mapsourceSplitRetiresItsBaselineGrant` fails with
  `the mapsource port row must be declared in architecture/structure.tsv`, XML `tests="1" failures="1"`), green
  after the move (`tests="1" failures="0"` and `StructureReportTest` `tests="3" failures="0"`).
- Sensor row: `tools/sensors/metrics/package-cohesion.sh` measures the declared rows; after the split both
  `core.mapsource` (15 files) and `core.mapsource.port` (12 files) are below the row's `minFiles` floor of 20, so
  the row reports them as out of scope and carries no cohesion condition for #1635.
- Gate: the loop's gate runs `./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`,
  `./gradlew :app:assembleMobileDebug --no-build-cache`, `tools/check-compose-sandbox-rule.sh` and
  `tools/tests/check-compose-sandbox-rule-selftest.sh` over the archived tree. No instrumented or on-device
  step: the change moves no behaviour, alters no rendered pixel and touches no UI.
- No guideline edit is owed: the migration follows the rules already owned by `guidelines/Structure.md`
  section 5 and the sensor rule recorded in section 6; no rule, threshold or contract changes here.
