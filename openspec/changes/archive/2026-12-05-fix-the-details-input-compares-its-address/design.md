# Design — the details input carries the address's content into its equality

## Root cause

`DetailsInput` (`DetailsInput.kt:19`) is a `data class` with six fields, one of them an array:
`val resolvedAddress: Array<String>?` (`:25`), the reverse lookup's `[street, houseNumber, adminRegion,
postalArea]` tuple as the native client returns it (`client.getAddressAt`, `LocationDetailsSheet.kt:135`). A data
class's generated `equals` compares each field with `==`, and for an array field `Array.equals` *is*
`Object.equals` — reference identity. The generated `hashCode` is `resolvedAddress.hashCode()`, the identity hash.
So two inputs whose five scalar fields and whose address *entries* are equal are unequal whenever the two arrays are
two objects, which is always in production: each details view builds its own array from its own lookup. The
analysis reports that pair as `kotlin:S6218` on this file, and the base run shows the mechanism directly
(`evidence/red-on-base.xml`, 2026-12-05T04:54:04.828Z): two `DetailsInput`s print identically and fail `assertEquals`.

## The single fix

One override pair in the same file:

- `equals` (`DetailsInput.kt:32`) compares the five scalar fields as before and the array through
  `resolvedAddress.contentEquals(other.resolvedAddress)` — `kotlin.collections.contentEquals` on `Array<T>?` is
  null-safe and element-wise, so a null address still equals a null address and nothing else.
- `hashCode` (`:44`) folds the same six fields in the same order, with `resolvedAddress?.contentHashCode() ?: 0`,
  so equal values hash equally — the contract the generated pair broke.

The field keeps the `Array<String>?` type: it is the type the native reverse lookup returns, so the model keeps the
boundary's shape and no construction site (the phone sheet, the three Android Auto sites, the tests' helper) copies
an array it already holds. The comparison is the thing that was wrong, and it now lives in the one file the finding
names.

Because the pair is overridden, the compiler generates neither, and `copy()`, `componentN()` and the rest of the
data-class surface are unchanged.

## Blast radius

One production file, `core/src/main/java/com/naviveylin/core/details/DetailsInput.kt`: the class gains a body with
two overrides, and nothing else in the file moves. One test file, the existing
`core/src/test/java/com/naviveylin/core/details/DetailsResolverTest.kt`: two cases added (`:495`, `:504`) and one
doc-comment sentence. No call site, no construction site, no resolver function and no UI code changes; `DetailsResolver`
reads `resolvedAddress` by index (`getOrNull`), which the override does not touch. No new file, so
`StructureReportTest`'s `files=869` figure is unchanged.

## Rollback

Revert the commit: the class goes back to the generated pair and `testTheSameResolvedAddressIsOneValue` fails again
exactly as the base run prints it — which is the state the item describes. Nothing is persisted and nothing is
migrated, so no data step is owed.

## Alternatives the evidence eliminated

- **Suppressing the rule** (`@Suppress`, or a `sonar.issue.ignore` entry for the file): the red case measures the
  value semantics themselves — two identical inputs, unequal — so an exclusion would hide a defect that is really
  there, and the sensor row counts *open findings*, so the item would come back with its premise intact.
- **Leaving the model and comparing content at the call sites**: no call site compares a `DetailsInput` today, so
  the case would have nothing to assert against, and the next caller that does compare inherits the defect
  silently. The data class's own promise is the thing that is wrong, so the fix belongs in the class.
- **Dropping `data`** and hand-writing the whole class: the same equality, plus `copy()`, `toString()` and
  `componentN()` written by hand — a larger diff with no behaviour the requirement asks for.
