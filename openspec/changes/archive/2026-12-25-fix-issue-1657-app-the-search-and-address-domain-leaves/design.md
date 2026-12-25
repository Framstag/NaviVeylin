# Design — the search-and-address domain leaves com.naviveylin.data for its own declared package

## D1 — The search-and-address files get their own platform row

`com.naviveylin.data` is a `platform`-kind row named after no domain and holds 21 production files on this
base against the ceiling of 15. The six search-and-address files are Android- and libosmscout-bound
(`android.content.Context`, `android.util.Log`, `android.provider.ContactsContract`,
`com.framstag.libosmscout.client`), so their kind is `platform`. Three shapes were considered:

- **Move the six files into `com.naviveylin.feature.addressbook`.** Rejected: a `feature` row may not import
  an Android type, and the platform callers that also name `feature/share` would end up hosting two
  features.
- **Leave the files in `com.naviveylin.data`.** Rejected: the row stays over the 15-file ceiling and the
  baseline grant would outlive the split.
- **Declare `app  com.naviveylin.searchaddress  platform  -  concept,port` as a new row.** Chosen. The
  package name names the domain, is not `platform/<name>`, and carries feature `-` like the
  `com.naviveylin.data` row, so it makes no mirror claim. The row set goes 60 → 61 — one row added, none
  re-pointed.

## D2 — The move changes no declaration and no behaviour

The six production files move to `app/src/main/java/com/naviveylin/searchaddress/` and change only their
`package` line. Their top-level declarations keep their names and members. The five test files that exercise
them move to `app/src/test/java/com/naviveylin/searchaddress/` with the same package change. Every importer
in `app/src/main`, `app/src/test` and `app/src/androidTest` is re-pointed to
`com.naviveylin.searchaddress`; the fully qualified `AddressBookRationaleStore` construct in
`MapCanvasScreenContent.kt` and the KDoc reference in `SearchHistoryDispatcherRuleTest.kt` move with them.

The `architecture/baseline.tsv` row-extent grant for `com.naviveylin.data` is removed because the package
falls to 15 files, at the ceiling. `StructureReportTest` reads 61 declaration rows and 7 outstanding
exemptions (one remaining row grant and six interface entries). The new `DataSearchAddressSplitTest` asserts
the row, the six moved files, the absence from `com.naviveylin.data`, the 15-file extent, and a passing
structure report.

## Alternatives eliminated

The alternatives named under D1 are the only shapes that preserve the package rules: adding a new platform
row is the one that closes the item without breaking the feature/Android or host-several-features rules.

## Rollback

Revert the one commit; the declaration, baseline, moved files, imports and tests move together.
