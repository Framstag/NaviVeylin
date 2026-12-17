# Tasks — the start window carries the presentation

## 1. The red case

- [x] 1.1 `StartWindowPresentationTest.aDarkStartWindowIsDark` — red on the base commit `ac8195e4` with this
      change's resource hunks reverted (`tests=2 failures=2 errors=0`, `2026-12-17T04:41:44.861Z`), green with them
      applied (`tests=2 failures=0 errors=0`, `2026-12-17T04:42:08.377Z`).
- [x] 1.2 `StartWindowPresentationTest.theSplashWindowNamesTheSameBackground` — same pair of runs.
- [x] 1.3 Revert-check: the same three hunks reverted are the red run 1.1 records; restored byte-for-byte, the
      class is green again (1.1's green run).

## 2. The resources

- [x] 2.1 `start_window_background` in `app/src/main/res/values/colors.xml` and in the new
      `app/src/main/res/values-night/colors.xml`, each definition cross-referencing the other — verified by 1.1.
- [x] 2.2 `android:windowBackground` in `app/src/main/res/values/themes.xml`'s `Theme.NaviVeylin` — verified by 1.1.
- [x] 2.3 `app/src/main/res/values-v31/themes.xml` repeating every base item and adding
      `android:windowSplashScreenBackground` — verified by 1.2.

## 3. Documents and evidence

- [x] 3.1 `guidelines/UI.md` §9's dark-mode section names the rule.
- [x] 3.2 `openspec validate the-start-window-carries-the-presentation --strict` passes.
- [x] 3.3 Structural checks stand in for a build task, because nothing here is compiled by this change:
      `bash tools/check-case-names.sh` (the two case names resolve in the `gradle` harness) and
      `bash tools/loop/evidence-check.sh <this change> --root .`. The project's own gate is run once for the item
      by the loop, not repeated as a task here.
