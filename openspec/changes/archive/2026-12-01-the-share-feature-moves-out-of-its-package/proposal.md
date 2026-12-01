# The share feature moves out of its own package

## Why

`architecture/baseline.tsv` carries one entry for `app/src/main/java/com/naviveylin/share/SharedLocationParser.kt`
under the rule *feature imports no Android type*, owned by `package-structure-feature-migration` — a change nobody
filed. The package it sits in, `com.naviveylin.share`, predates the five kinds: it carries no `feature/<name>` row,
so the ratchet cannot express the split the pilot established, and the entry it holds is one a two-file move
retires for good. The item is the cheapest child of epic #1049, "The structure ratchet's 45 exemptions name two
changes nobody filed".

Phase A read the two files and the fork the item names:

- `app/src/main/java/com/naviveylin/share/SharedLocationParser.kt:3` — imports `android.content.Intent`, so this
  is the Android-bound half.
- `app/src/main/java/com/naviveylin/share/SharedLocationHandler.kt:3` — imports only `javax.inject.*` and
  `kotlinx.coroutines.flow.*`, so this is the pure half.

The item's fork — "if the parser turns out to import an Android type it needs a `platform/share` row beside the
feature row — read the file before deciding" — therefore resolves the way it states: two rows, not one. The move
also carries a defect the naive split would introduce, and the design names it (D2).

## What Changes

- `architecture/structure.tsv`: the single row `app  com.naviveylin.share  feature  share  concept,port` becomes
  two — `app  com.naviveylin.feature.share  feature  share  concept,port` and
  `app  com.naviveylin.platform.share  platform  share  concept,port,feature/share`. The row set goes 34 → 35;
  that is one row split in two, not a package added.
- The pure types move with the feature. `SharedLocationRequest` and `SharedLocationOutcome` declare no Android type
  and are read by `SharedLocationHandler`, so they leave `SharedLocationParser.kt` for a new
  `feature/share/SharedLocationOutcome.kt`. The parser, now under `platform/share`, imports them from
  `feature/share` — the one edge the platform row declares (D2).
- `architecture/baseline.tsv`: the `SharedLocationParser.kt` entry is deleted, because the file's package is now a
  platform row and the platform kind permits `android.content.Intent`. The green run's outstanding-exemption
  figure drops 45 → 44.
- Every importer of `com.naviveylin.share.*` is updated: 66 files, of which 4 are the moved sources and tests. No
  file is renamed and no declaration changes its name, so the edit is the package line and the import lines only.
- `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt` carries the run's figures
  (rows 34 → 35, files 867 → 868, exemptions 45 → 44), which is the fourth figure the item's work step 3 promises.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

none — this is a migration that applies requirements already shipped in `openspec/specs/package-structure/spec.md`
(*A source file belongs to exactly one kind*, *a platform package mirrors a feature*) and
`openspec/specs/architecture-test-suite/spec.md` (*The baseline is shrink-only*, *A green run reports what it
verified*). It adds no requirement and changes no contract: the delta is the tree, and the existing requirements
are what prove it, through the check's own green run.

## Impact

- Declaration and ratchet: `architecture/structure.tsv`, `architecture/baseline.tsv`.
- Moved/added sources: `app/src/main/java/com/naviveylin/feature/share/SharedLocationHandler.kt` (moved),
  `.../feature/share/SharedLocationOutcome.kt` (new), `.../platform/share/SharedLocationParser.kt` (moved); the two
  matching test sources move with them.
- 66 importing files under `app/src/main/java`, `app/src/test/java`, `auto` and `core` — import lines only. One of
  them is `app/src/test/java/com/naviveylin/ui/settings/SettingsSurfaceTest.kt`, whose single import is
  unavoidable: it names `SharedLocationHandler`, which no longer resolves under the old package. The change touches
  nothing else under `ui/settings/`, and nothing under `ui/settings/specs/`.
- `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt` — three figures and one comment.
- Additive, not breaking: the moved types keep their names, their members, their KDoc and their behaviour. There is
  no manifest, resource, Gradle or native-boundary change, and no runtime path changes.
- Rollback: `git revert` of the one commit. The declaration, the baseline and the imports move together, so a
  partial revert is the only state that would leave the check red.
- Guideline documents are unchanged: no document enumerates a package, so none names `com.naviveylin.share`
  (`guidelines/Structure.md` §1, §6).

surface: 2 declaration files, 3 moved-or-new sources and 66 import sites —
`grep -rl 'com\.naviveylin\.share\.' app auto core --include='*.kt' --include='*.java' | wc -l` (66 before, 0
after), and `grep -vc '^#\|^$' architecture/structure.tsv architecture/baseline.tsv` (35 rows, 44 entries).
