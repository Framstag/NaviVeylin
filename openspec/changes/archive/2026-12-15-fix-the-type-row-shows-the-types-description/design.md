# Design — the type row shows the type's description

LOOP-ROUTE: guidelines/UIPhone.md §5

## Root cause

The native description service publishes the object type's *technical name* as the `General/Type` entry's value
(`DescriptionService.cpp:144-158`, `buffer.GetType()->GetName()`), because `DescriptionService::GetDescription`
takes no language and cannot localize the row where it is built. The app renders that value verbatim
(`LocationDetailsSheet.kt:504-506`), and `DetailsResolver.filterDisplayEntries` — the one list both details views
render their rows from — passed it through unchanged. The localized label therefore sat over an untranslated
identifier.

## The single fix

One substitution in `DetailsResolver.filterDisplayEntries`: when the entry is `sectionKey == "General"` and
`labelKey == "Type"`, the value the row shows is `input.description.getObjectTypeDescription()`, taken when it is
non-blank, and the entry's own value otherwise. The returned entry is a copy, so the native `ObjectDescription` the
bridge marshalled is never mutated:

```kotlin
val shown = entry.shownValue(input)          // the type description for General/Type, else entry.value
if (shown == entry.value) entry else entry.withValue(shown)
```

The value is already on the object the dialog holds (`ObjectDescription.java:156`, filled by the bridge at
`OSMScoutClient.cpp:4366`, marshalled at `:6202`), so nothing has to be asked of the native layer.

## Alternatives the evidence eliminated

1. **Thread a description language into `DescriptionService::GetDescription` and localize the row natively.**
   Eliminated: it changes a submodule API along every processor for a value the bridge already resolves
   (`ResolveTypeDescription`) onto the object the dialog is showing. The item eliminates the route rather than
   weighing it, and no Kotlin file needs a new native call.
2. **Substitute in the phone composable** (`LocationDetailsSheet.kt:504-506`), which is the shape the item's
   "single fix" sentence names. Eliminated: the car details screen renders the same `displayEntries` list
   (`DetailsScreen.kt:707-713`), so a view-side substitution leaves the car on the identifier and creates a second
   place that decides what a row's value is — the drift `guidelines/UI.md` §6 exists to prevent ("One `DetailsData`
   bundle (`DetailsResolver.resolve`) is consumed by both UIs — never re-derive per view; extend the resolver
   instead"). The substitution is still app-side render, which is
   what the item asks for; it sits in the render *data* both renderers read instead of in one of them.
3. **Filter the `Type` row out entirely.** Eliminated: the row states the object's kind, and a surface that drops it
   shows less than the native vocabulary offers; the fallback (keep the identifier) is the shape the sibling rule
   for search results already uses.

## The delta's shape

The delta is one ADDED requirement, not a MODIFIED one. `openspec/specs/enhanced-details-sheet/spec.md:56`
("show `Type: restaurant` …") is the sentence the defect contradicts, and it is correct as written — it is the
*code* that never produced it. Rewriting that requirement would have restated text that becomes true once the value
rule holds, so the shipped requirement stays as it is and the rule lands beside it.

## Blast radius

- `DetailsResolver.filterDisplayEntries` has exactly one production caller (`DetailsResolver.resolve`,
  `DetailsResolver.kt:207`) and two test call sites before this change (four after it); the whole surface is
  `tools/look.sh 'filterDisplayEntries'` — 4 matches in 2 files before this change, 7 after it (the added test call
  sites and the design's own quote).
- `resolveName`, `resolveAddress` and `resolveArea` read `input.description.entries` directly, not the filtered
  list, so title and address resolution are untouched.
- The car's `DetailsScreen.buildAttributeList` renders `data.displayEntries`, so its `Type` row's value changes with
  the phone's; its row titles stay the raw native keys, which is the parity follow-up
  `guidelines/UIPhone.md:47` already records. `auto-destination-details` states no requirement about the Type row's
  value, so no delta is owed in that capability — its own case
  (`DetailsScreenTest.theTypeRowShowsTheTypeDescriptionRatherThanTheIdentifier`) is the coverage.
- No resource, string, API or signature change; `DescriptionLabels` is untouched (the label was already right).

## Rollback

Revert this change's diff: `filterDisplayEntries` returns the entries unchanged again and both surfaces show the
identifier. The stored data and the spec's example are unaffected, so nothing else needs undoing.

## Verification

- Red on HEAD `27b75db4` (before the fix), one case per surface plus the resolver case and the fallback case:
  `DetailsResolverTest` tests=38 failures=1, `LocationDetailsDialogComposeTest` tests=26 failures=1,
  `DetailsScreenTest` tests=34 failures=1.
- Revert-check: with `shownValue`'s `General/Type` condition forced false (the substitution removed),
  `DetailsResolverTest.typeRowShowsTheTypeDescription` fails — tests=38 failures=1 (2026-12-15T01:18:50.865Z);
  restored, the three suites are green again.
