# Tasks — fix-the-navigation-session-is-under-the-size-bound

No requirement changes, so no task changes a spec; each task names the shipped requirement that holds the claim it
verifies: `backlog-sensors` — "A source file's size is a declared check"
(`openspec/specs/backlog-sensors/spec.md:508`), the row whose fingerprint the item closes under.

## 1. Before the move — the numbers the delta must move

- [x] 1.1 Take the red number with the row's own measurement, not a second copy of it:
  `./tools/sensors/run.sh --only source-size` → `source-size: lines=1005 path=…NavigationSession.kt`,
  `verdict=violation measurement=1005 issue=1305` under fingerprint `0c526ede…` on base
  `321c86f6c05751e9eb28e1983b17a5f87c57bb44` (`evidence/red-probe-head.log`). Parent: `backlog-sensors` — the row
  files one item per path, over the bound, and closes it when the path drops under.
- [x] 1.2 Count the surface the move touches before fixing the plan:
  `tools/look.sh 'showStartupFailure|retryStartup|showCarFailure' --path auto/src` → 3 definitions, 5 call sites
  (`NavigationSession.kt:417`, `:549`, `:564`, `:591`, `:725`) and one test comment that names `retryStartup`; no
  case names the file a member lives in. Parent: the same requirement — a per-file row is moved by a per-file
  change, and a move that needs no call-site edit adds no case.

## 2. The move

- [x] 2.1 `showStartupFailure`, `retryStartup`, `showCarFailure` → `NavigationSessionNotices.kt` as
  `NavigationSession.` extensions, 49 lines out of the class and 49 into the file that already holds the three
  seams they call (`showError`, `failureNoticeText`, `scheduleSurfaceFailureReport`). Verified by 3.2
  (`RoutingFailureNoticeTest`, `NavigationSessionRestoreTest`).
- [x] 2.2 The two members the moved bodies read go `private` → `internal` — `navigationScreen` and `startWarmup` —
  the visibility the class already gives every field a sibling file reads. Verified by 3.1 and 3.2.
- [x] 2.3 No new file and no deleted file, so `architecture/structure.tsv` gains no row and
  `com.naviveylin.auto.navigation` keeps the 15 production files it holds today
  (`DeclarationRules.ROW_EXTENT_CEILING`, `architecture/src/main/kotlin/com/naviveylin/architecture/DeclarationRules.kt:37`).
  Verified by 3.2 (`StructureScopeTest`, `StructureDeclarationTest`, `StructureBaselineTest`, `ExtentRuleTest`).

## 3. Verification

- [x] 3.1 `./gradlew :auto:compileDebugKotlin` — the moved bodies compile against the class they extend.
- [x] 3.2 `./gradlew :auto:testDebugUnitTest :architecture:test` — 1 020 + 48 cases, green; the focused XMLs are in
  `evidence/` (`RoutingFailureNoticeTest` `tests="6" failures="0"`, `NavigationSessionRestoreTest`
  `tests="10" failures="0"`, and the 14 architecture classes); the whole run's totals, and the commands that take
  them, are in `evidence/test-tally.txt` (auto 1 020 cases over 105 classes, architecture 48 over 14).
- [x] 3.3 `SENSORS_THRESHOLD=1000 SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"path":"auto/src/main/java/com/naviveylin/auto/navigation/NavigationSession.kt"}}]' bash tools/sensors/metrics/source-size.sh`
  → `"measurement":"956","verdict":"clear"` (`evidence/green-probe.log`). Parent: `backlog-sensors` — the row's
  clearing pass is what closes the item.
- [x] 3.4 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-navigation-session-is-under-the-size-bound --root .`
  — green.
- [x] 3.5 `openspec archive --yes` — the change is archived with no delta to merge (it carries no `specs/`).

## 4. Review round 1 — the one blocking finding

- [x] 4.1 `showStartupFailure`'s doc comment moves with the member it describes. The comment
  `/** Surface an actionable error (with Retry) on top of the root screen. */` left `NavigationSession.kt`, where the
  move had left it above `private fun initialScreen(): Screen` — a function that surfaces no error — and sits above
  `internal fun NavigationSession.showStartupFailure(message: String)` in `NavigationSessionNotices.kt:386-387`,
  byte-identical to its original, as the two sibling moved members' doc comments are
  (`NavigationSessionNotices.kt:402-403`, `:422-423`). The file's own line count is 956 (`evidence/green-probe.log`).
