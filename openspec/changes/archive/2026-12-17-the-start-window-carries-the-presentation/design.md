# Design — the start window carries the presentation

## The shape, in one sentence

The window the platform creates before the first Compose frame is painted from a colour resource that carries a
night-qualified twin, so the platform resolves the presentation before any app code runs.

## Root cause

`Theme.NaviVeylin` (`app/src/main/res/values/themes.xml:3`) inherits `android:Theme.Material.Light.NoActionBar`
and declares no `android:windowBackground`. The window the system creates for the activity therefore falls back
to the light parent's background — white — and no night-qualified value directory exists in the tree, so nothing
can override it. The composition draws nothing until the start map resolves off the main thread
(`app/src/main/java/com/naviveylin/ui/NavGraph.kt:48`), which is exactly the span that window covers.

## The fix

One mechanism, three resource facts:

1. `start_window_background` is defined twice — `values/colors.xml` (`#FFFFFFFF`) and the new
   `values-night/colors.xml` (`#FF121212`) — and the two definitions carry comments pointing at each other.
   Values are the light and dark `BackgroundLight`/`SurfaceLight` and `BackgroundDark`/`SurfaceDark` already in
   `app/src/main/java/com/naviveylin/ui/theme/Color.kt`, so the window and the first Compose frame are one colour.
2. `values/themes.xml`'s `Theme.NaviVeylin` names it as `android:windowBackground`.
3. The new `values-v31/themes.xml` repeats every item of the base theme — a qualified style replaces the base
   one wholesale, so an omission there would silently drop a bar colour — and adds
   `android:windowSplashScreenBackground` naming the same resource.

The qualifier is the whole point: `values-night/` is resolved by the platform from `uiMode` during window
creation, before `MainActivity.onCreate`, so nothing has to run for the window to be right.

## Blast radius

- Two new resource files, one colour added to an existing file, one item added to the start theme. No Kotlin, no
  manifest change, no Compose code, no native code, no dependency.
- `guidelines/UI.md` §9 gains one rule; spec `dark-mode` gains one requirement.
- Both flavors (`mobile`, `automotive`) and both manifests that name the theme
  (`app/src/main/AndroidManifest.xml:57`, `:63`) share the one style, so both builds are covered by the same edit.

## Rollback

Revert the four resource hunks and the guideline clause; the theme returns to the light parent's background,
which is today's behaviour. Nothing reads `start_window_background` from code, so no Kotlin can break.

## Alternatives eliminated

- **Decide the presentation in Kotlin in the start window and hand it to the map** (the first version of this
  change). Eliminated by the owner's recorded decision and by the item: the window the *system* creates exists
  before any composable, so a Kotlin handover cannot paint it — it would fix the Compose surface and leave the
  observed white frame in place, and it needs a device round for a value the platform already resolves.
- **Hold the window on screen until the map is ready** (a keep-on-screen splash). Rejected by the item: this app
  starts fast, and a held window costs perceived start time where it was buying nothing.
- **An animated splash icon.** Rejected by the item: it draws frames while the database opens, on the one thread
  whose work it would be covering.
- **A hard-coded dark window background.** Eliminated by the item's Cause: it fixes the dark case by making every
  light start flash dark.

## Bounds, stated

- A resource qualifier follows the **system** night mode. A start whose dark presentation comes from the app's own
  preference forced **On** while the system is light still draws the light window; the preference is read after
  the window exists. That case is outside this change by the owner's decision (resources only, no Kotlin) and is
  recorded here so a later reader does not read the fix as covering it.
- The ambient-light option is likewise invisible to the window: it is a sensor reading taken after the activity
  starts.

## Open decisions

none
