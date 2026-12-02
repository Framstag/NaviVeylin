# Revert-check — the two cases fail when the hop is removed

The invariant this change adds is "an off-main write is applied on the main dispatcher". Two cases assert
it, and the pair below is the same case file measured against two production trees. No marker is left in
the source.

**The mutation.** `app/src/main/java/com/naviveylin/ui/mapmanager/BasemapViewModel.kt` was replaced by the
file at HEAD (`git show HEAD:… > BasemapViewModel.kt`) — i.e. `mainDispatcher`, `publish`,
`publishFromCallback` and the nine calls that use them are gone, and the seven state writes are back on the
thread the work ran on. Nothing else was touched: the case file, the fixtures and the helper were the ones
the change ships.

**Red** — `./gradlew :app:testAutomotiveDebugUnitTest --tests
'com.naviveylin.ui.mapmanager.BasemapSourceSelectionTest' -PforceTests`:
`tests="10" skipped="0" failures="2" errors="0"`
(`red-on-head-BasemapSourceSelectionTest.xml`, `.pi/issue-loop/items/1024/red-on-head-4.log`), and the two
failures are the two cases the change adds, each at its first assertion:

- `theProbesResultIsPublishedOnTheMainDispatcher` — "the probe's result is not published from the worker
  thread", expected `availability=Unknown`, was `availability=Available`;
- `theDownloadCompletionsStateIsPublishedOnTheMainDispatcher` — "the listener's state is not published from
  the calling thread", expected `progress=0`, was `progress=100`.

Both are the right reason: the worker's scheduler ran the write itself, which is what the change forbids.
The eight other cases in the class stay green under the mutation, so the failure is the case's own and not
the fixture's.

**Green** — the file restored byte-for-byte from the copy taken before the mutation, the same command:
`tests="10" skipped="0" failures="0" errors="0"` (`green-BasemapSourceSelectionTest.xml`), plus the class
the scan reported, `BasemapSectionComposeTest`: `tests="5" failures="0" errors="0"`
(`green-BasemapSectionComposeTest.xml`).
