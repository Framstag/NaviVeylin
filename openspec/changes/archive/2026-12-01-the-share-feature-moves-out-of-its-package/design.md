# Design — The share feature moves out of its own package

## D1 — Two rows, not one

The item states one fork and resolves it from the file: the parser imports `android.content.Intent`, so it cannot
live under a `feature` row, because *a feature is Android-free* is a shipped requirement
(`openspec/specs/package-structure/spec.md`).

The alternatives were:

- **One `feature/share` row, the Android import exempted.** Impossible: a feature row may not hold an Android
  import at all, and the exemption that lets it today is exactly the entry this change exists to delete. Keeping
  it would make the change a no-op that renames a package.
- **One `platform/share` row.** Impossible: the mirror rule refuses a platform row with no matching
  `feature/<name>` row, and the handler — the pure half — would then have to sit in `platform/share` to be
  declared at all.
- **Two rows.** Chosen. It is what the pilot did for favourites (`feature/favourites` + `platform/favourites`), it
  is what the item says falls out of reading the file, and it makes the ratchet express the split instead of
  exempting it.

Risk: the row set grows by one. That is bookkeeping, not structure — one row was split in two, and the check's own
summary line states the new numbers, so the growth is visible.

## D2 — The pure types move into the feature, and the parser imports them

`SharedLocationParser.kt` holds three declarations, not one: the parser class, and the two types that pass through
it — `SharedLocationRequest` (a data class) and `SharedLocationOutcome` (a sealed interface). The handler and its
test read both. Moving the file as it stands would therefore make `feature/share/SharedLocationHandler.kt` import
`com.naviveylin.platform.share.SharedLocationOutcome` — a feature importing a platform package, which the rule
*feature imports nothing upward* refuses.

The alternatives were:

- **Leave the types in `platform/share`.** Eliminated by the upward edge above; the change would land the exact
  violation the baseline exists to report.
- **Move the types to `com.naviveylin.concept`.** Eliminated on meaning: `concept` holds the skeleton every feature
  is made of (*concept is self-contained*, and its app-side row imports nothing of ours), while `SharedLocation*`
  is one feature's own vocabulary — the same reason `FavoriteOrder` and `GroupOrder` sit in
  `feature/favourites` and not in `concept`.
- **Move the types into `feature/share`.** Chosen: the parser under `platform/share` then imports them from
  `feature/share`, which is the one edge its row declares (`concept,port,feature/share`), and the feature package
  becomes readable without the Android runtime.

They land in a new file, `feature/share/SharedLocationOutcome.kt`, carrying the KDoc they had; the class they
served keeps its name, its constructor and its behaviour, so no call site changes beyond its import line.

Risk: one source file more than the tree had (files 867 → 868). Accepted, and stated in the report's figures.

## D3 — The declaration is edited; no rule changes

No row is added to `LayerRules` or `DeclarationRules`, and no new kind is introduced: the five kinds and their
edges already say everything this package needs. The change edits `architecture/structure.tsv` (one row becomes
two) and deletes one `architecture/baseline.tsv` entry, whose subject no longer violates its rule. That is the
whole of the ratchet's side of the move, and it is why the change is one feature's migration and not a rules
change (`guidelines/Structure.md` §3, §5).

A change that edited a baselined file owes the entry's removal or a stated reason (`guidelines/Structure.md` §5):
the entry is removed here, and the parser's file is the one that moved.

## D4 — The report's figures come from the run, not from arithmetic

`StructureReportTest.greenRunPrintsFigures` asserts the four numbers a green run prints, so it is the change's own
red case: it fails on the moved tree with `rows=35 files=868 exemptions=44 rules=10` printed in the assertion
message, and the figures in the test are then set from that line. Nothing is derived by hand — the row split, the
new source file and the deleted entry all move numbers the test states.

## D5 — One settings test is touched, and only its import line

`app/src/test/java/com/naviveylin/ui/settings/SettingsSurfaceTest.kt` imports `SharedLocationHandler` to assert
that a share reaching the surface is carried. The package it names no longer exists, so the import line changes
with every other one; nothing else in that file, in `ui/settings/` or in `ui/settings/specs/` is touched. The
alternative — leaving the old package in place for one test — would leave the migration half-done and the
declaration claiming a package the tree still has.

## Verification

- The check's own run: `./gradlew :architecture:test -PforceTests --no-build-cache`, whose green line prints the
  four figures.
- The gate: `./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache` over `:app`, `:auto`, `:core` and
  `:architecture`, quoted with its XML tallies in the change's evidence. `-PjvmTestsOnly` because the worktree
  carries no native build; the exclusion is named rather than implied.
- Falsification: one mutation — the `platform/share` row's kind changed to `feature` — must turn
  `StructureReportTest.greenRunPrintsFigures` red, because the project's own tree then holds an Android import
  under a feature row. Restore, re-run forced, green.
- No on-device step: the change moves no behaviour, alters no rendered pixel and touches no manifest, so there is
  nothing a device could show that the suites do not.

## Open decisions

none
