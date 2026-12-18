# Group 4 (tasks 4.1–4.5) — what ran, and the two reds the gate will meet

Written by the item's second worker (#901), on the tree the run carried forward from the process it
ended: base `4c7202eb`, 12 tracked files changed, one new test (`SettingsSurfaceCarAnchorTest`),
523 insertions / 950 deletions.

## What the carried tree still owed, and what was done

- **A left-over mutation.** `specs/NavigationTopic.kt:150` stood as
  `internal val navigationTopicRows: List<SettingSpec> = emptyList<SettingSpec>().also { listOf(` —
  the killed process's red-mutation edit, never restored, and a `}` short of compiling. Restored to
  `internal val navigationTopicRows: List<SettingSpec> = listOf(`; the mutation's own record is
  `../../../../.pi/issue-loop/items/901/red-mutation-group-4-*.xml` (SettingsSurfaceTest 6 of 23,
  SettingsSurfaceCarAnchorTest 4 of 4 failing while it stood).
- **A case that awaited the file but asserted the map.**
  `SettingsSurfaceTest#aChangePersistsWithoutASaveAction` waited for the settings *file*
  (`awaitStored`), then asserted the map's own state — and `SettingsController.update` publishes the
  document only once `SettingsStorage.update` returns, on the scheduler `awaitStored` had already
  drained. The two land in either order. The case now waits (bounded, 5 s) on the condition it
  asserts, draining the rule's scheduler between polls; the assertion itself is unchanged. Without
  this the case was red in every full mobile run of the carried tree (three of three, `21:38` local
  last) and green in the automotive one; it is green in both now.

## The runs this round took (change root `.pi/worktrees/loop`)

| step | result | report |
|---|---|---|
| `:app:testMobileDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache` | 2320 tests, 1 failed (`SymbolIconPreferenceTest#aChangeReachesTheClientOnceAndIsPersisted`) | `TEST-...SettingsSurfaceTest-mobile.xml` tests=23 failures=0, `TEST-...SettingsSurfaceCarAnchorTest-mobile.xml` 4/0, `TEST-...LocationOptionsOverlayComposeTest-mobile.xml` 16/0, `TEST-...RoutingProfileBuilderTest-mobile.xml` 5/0, `TEST-...SettingsRegistryTest-mobile.xml` 4/0 |
| `:app:testAutomotiveDebugUnitTest -PforceTests -PjvmTestsOnly --no-build-cache` | 2320 tests, the same single failure | the `-automotive` twins beside this note's copies |
| `:architecture:test -PforceTests -PjvmTestsOnly --no-build-cache` | green | `StructureReportTest` asserts the source-file count, which this delta moves 859 → 860 (the new test); its four changed lines are that count |

XMLs are copied into the item's evidence directory
(`.pi/issue-loop/items/901/`), one file per class and variant.

## The one red, and why it is the base's

`SymbolIconPreferenceTest#aChangeReachesTheClientOnceAndIsPersisted` asserts
`client.preferSymbolIconsCalls == listOf(true)` and reads `[true, false, true]` — three pushes for one
write. **Measured on the base**, with this delta reverted out of the tree (`git show
4c7202eb:<path>` over the 12 changed paths, the new test moved aside):

- `:app:testMobileDebugUnitTest … --tests com.naviveylin.ui.map.SymbolIconPreferenceTest` —
  `5 tests completed, 1 failed`, XML `base-red-mobile-TEST-com.naviveylin.ui.map.SymbolIconPreferenceTest.xml`
  (tests=5 failures=1, 2026-11-20T20:2xZ), the same assertion and the same message.
- the automotive twin, `base-red-automotive-…xml`, identical verdict.
- the whole mobile suite on that same base tree: 2321 tests, 1 failed — the same case.

The delta does not touch the pair that produces the pushes (`MapCanvasViewModelSettings.kt`
`applyPreferSymbolIcons`/`followSurfaceWrites`, `MapCanvasViewModel*`, `SettingsController`,
`SymbolIconPreferenceTest` — none of them in `git diff 4c7202eb`), which is why the base carries it.
`guidelines/BuildEvidence.md` §4d subtracts a red the base carried from the tally, by pair; the two
`base-red-*` XMLs are that pair. The tree was restored to the delta afterwards, and
`git diff --stat 4c7202eb` again reads 12 files, 523 insertions, 950 deletions.

## Not this round's

- The gate itself: deferred by the run to a fresh child after a pre-gate review; no gate was run here
  and no `LOOP-GATE` figure is claimed.
- The change's pointers, delta application and archive: the gate child's.
