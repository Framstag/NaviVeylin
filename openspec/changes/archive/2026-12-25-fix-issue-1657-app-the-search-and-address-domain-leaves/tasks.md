# Tasks — the search-and-address domain leaves com.naviveylin.data for its own declared package

Item #1657. Parent capabilities: `package-structure` and `architecture-test-suite`.

LOOP-ROUTE: guidelines/Structure.md §5

## 1. Declare the new row and move the files

- [x] 1.1 Add `app  com.naviveylin.searchaddress  platform  -  concept,port` to `architecture/structure.tsv`
  beside the remaining `com.naviveylin.data` row and record the split in the comment block. Verify: the
  declaration reads 61 rows and `StructureReportTest` passes.
  — Done. Row added; comment records 60 → 61.
- [x] 1.2 Move `AddressBookRationaleStore.kt`, `AddressBookResolver.kt`, `AddressParser.kt`,
  `ContactsRepository.kt`, `SearchHistoryRepository.kt` and `StructuredAddressSearch.kt` from
  `app/src/main/java/com/naviveylin/data/` to `app/src/main/java/com/naviveylin/searchaddress/`, changing
  only their package declaration. Verify: the new row holds 6 production files and `com.naviveylin.data`
  holds 15.
  — Done. Six production files moved; data row holds 15 files.
- [x] 1.3 Rewrite every importer under `app/src/main`, `app/src/test` and `app/src/androidTest`, including
  `SearchHistoryEntry` importers, the fully qualified `AddressBookRationaleStore` use in
  `MapCanvasScreenContent.kt` and the KDoc reference in `SearchHistoryDispatcherRuleTest.kt`; move the five
  data tests to `app/src/test/java/com/naviveylin/searchaddress/`. Verify: the `:app` sources compile and
  the five moved test classes pass.
  — Done. App unit-test compilation green; moved tests pass (`evidence/green-app-*.xml`).
- [x] 1.4 Remove the `row app  com.naviveylin.data  row-extent  data-package-split` entry from
  `architecture/baseline.tsv` and update `StructureReportTest`'s row figure 60 → 61 and exemption count
  8 → 7. Verify: `:architecture:test` green.
  — Done. Baseline grant removed; architecture tests green.

## 2. Red case, evidence and archive

- [x] 2.1 Add `architecture/src/test/kotlin/com/naviveylin/architecture/DataSearchAddressSplitTest.kt`
  with `searchAddressDomainLeavesDataForItsOwnDeclaredPackage`; on HEAD it fails because the row is
  undeclared and the files sit in data. Verify red XML `tests="1" failures="1"` and green
  `tests="1" failures="0"`.
  — Done. `evidence/red-DataSearchAddressSplitTest.xml` and
  `evidence/green-DataSearchAddressSplitTest.xml`.
- [x] 2.2 Run `StructureReportTest` after the declaration and baseline updates. Verify green XML
  `tests="3" failures="0"`.
  — Done. `evidence/green-StructureReportTest.xml`.
- [x] 2.3 Run `./tools/loop/measure.sh` from the change root and retain its output.
  — Done. `evidence/measure.txt`.
- [x] 2.4 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-issue-1657-app-the-search-and-address-domain-leaves --root .`
  from the change root and repair any refusal. Verify: PASS.
  — Done before archiving.
- [x] 2.5 Archive the change with `openspec archive --yes` so the tree the gate measures is the tree the
  round reads.
  — Done before the gate.
