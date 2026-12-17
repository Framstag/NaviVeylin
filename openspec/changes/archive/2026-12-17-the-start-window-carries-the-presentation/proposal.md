# The start window carries the presentation

Re-authored 2026-12-17 on the owner's recorded decision (option 1: "re-author the change as the resource-only
fix"). The first version of this change decided the presentation in Kotlin, in the start window's composable,
and handed it to the map; the item's Work and the recorded decision exclude that mechanism — it buys a device
round for a value the platform already resolves, and it leaves the window the *system* creates still
backgroundless.

## Why

The window the platform draws before the first Compose frame has no background of its own. The start theme
declares two items, both transparent bar colours, and inherits `android:Theme.Material.Light.NoActionBar`
(`app/src/main/res/values/themes.xml:3`), so that window resolves the light parent's background whatever
presentation the app is about to start in; the tree carries no night-qualified value directory at all
(`app/src/main/res/values-night/` does not exist on the base commit, and neither does
`app/src/main/res/values-v31/`). The composition draws nothing until the start map resolves off the main thread
(`app/src/main/java/com/naviveylin/ui/NavGraph.kt:48` — `if (destination == null) return // still loading`), so
the white window covers the whole resolve and sits behind the native database open and the renderer build.

Red test — `StartWindowPresentationTest`, on the base commit `ac8195e4` with this change's three resource hunks
reverted: `tests=2 failures=2 errors=0` (`2026-12-17T04:41:44.861Z`, XML in `evidence/`). Green with them applied:
`tests=2 failures=0 errors=0` (`2026-12-17T04:42:08.377Z`).

Owning requirement: spec `dark-mode`, new requirement "The window before the first frame carries the
presentation". No shipped requirement stated what that window shows — the dark-mode capability covers the map
surface, the app-drawn controls and the host chrome, not the window the system creates — so this adds one rather
than contradicting an existing one.

Route: `guidelines/UI.md` §9.

LOOP-ROUTE: guidelines/UI.md §9

## What changes

1. **A window-background colour with a night-qualified twin** — `start_window_background` in
   `app/src/main/res/values/colors.xml` (white, the light `BackgroundLight`/`SurfaceLight` value) and in the new
   `app/src/main/res/values-night/colors.xml` (`#FF121212`, the dark `BackgroundDark`/`SurfaceDark` value), each
   definition cross-referencing the other.
2. **The start theme paints that colour** — `android:windowBackground` in
   `app/src/main/res/values/themes.xml`'s `Theme.NaviVeylin`.
3. **Android 12+'s splash names the same colour** — a new `app/src/main/res/values-v31/themes.xml` that repeats
   every item of the base theme (a qualified style replaces the base one wholesale) and adds
   `android:windowSplashScreenBackground` pointing at the same resource. No animated icon.
4. **One requirement and one guideline clause** — spec `dark-mode` and `guidelines/UI.md` §9.

No Kotlin, no dependency, no keep-on-screen gate.

## Impact

- `app/src/main/res/values/colors.xml`, `values-night/colors.xml` (new), `values/themes.xml`,
  `values-v31/themes.xml` (new) — resources only.
- `guidelines/UI.md` §9 — one rule appended to the dark-mode section.
- Cases: `StartWindowPresentationTest#aDarkStartWindowIsDark`,
  `StartWindowPresentationTest#theSplashWindowNamesTheSameBackground`.

## surface

surface: 2 cases added, 0 rewritten, 0 fixtures realigned, 4 resource files touched (2 new) —
`bash tools/look.sh 'Theme.NaviVeylin'` (3 matches in 2 files: `app/src/main/res/values/themes.xml`,
`app/src/main/AndroidManifest.xml`) and `bash tools/look.sh 'windowBackground'` (0 matches in 0 files before this
change, so the rule has no other carrier in the tree).
