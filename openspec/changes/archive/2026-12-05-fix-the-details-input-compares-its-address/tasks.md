# Tasks — the details input compares its resolved address by content

- LOOP-ROUTE: guidelines/BuildEvidence.md §7

## 1. The cases, red

- [x] 1.1 `core/src/test/java/com/naviveylin/core/details/DetailsResolverTest.kt:495`:
      `testTheSameResolvedAddressIsOneValue` — two inputs built from two distinct arrays holding the same
      `[street, houseNumber, adminRegion, postalArea]` are equal and hash alike.
- [x] 1.2 `:504` `testADifferentResolvedAddressIsAnotherValue` — a differing house number makes them two values, so an
      `equals` that answers `true` unconditionally fails the pair.
- [x] 1.3 Both run on the base commit and fail for the finding's reason: `tests=36 failures=1`,
      `2026-12-05T04:54:04.828Z`, two inputs that print identically and are unequal
      (`evidence/red-on-base.xml`, `evidence/red-on-base.log`). No new file — the cases went into the file that
      already holds the input's construction helper, so `StructureReportTest`'s `files=869` stays true.

## 2. The fix

- [x] 2.1 `DetailsInput.equals` (`DetailsInput.kt:32`) — the five scalar fields as before, and `resolvedAddress`
      through `contentEquals`, which is null-safe on `Array<T>?`.
- [x] 2.2 `DetailsInput.hashCode` (`:44`) — the same six fields folded in the same order, the address through
      `contentHashCode`, so equal values hash equally.
- [x] 2.3 The data-class surface is unchanged (`copy`, `componentN`) and no construction site moves: the field keeps
      the `Array<String>?` the native reverse lookup returns, and `DetailsResolver`'s index reads are untouched.

## 3. Verification

- [x] 3.1 With the pair in place the same command is green, suite unchanged: `tests=36 failures=0`,
      `2026-12-05T04:54:41.245Z` (`evidence/green-on-change.xml`), and the file's 34 pre-existing cases stay green
      unedited.
- [x] 3.2 Revert-check: the base commit carries no override, so the red run *is* the state without the pair (the same
      case fails, `evidence/red-on-base.xml`) and the green run is the state with it. No separate mutation is owed.
- [x] 3.3 `./tools/loop/gate.sh` green, its tally quoted in the worker's report block.
- [ ] 3.4 SonarQube Cloud reports no `kotlin:S6218` finding for `DetailsInput.kt` on the next analysis of `main` —
      the re-report is the analysis's, so this task is the item's closure condition, not a step of this change.
