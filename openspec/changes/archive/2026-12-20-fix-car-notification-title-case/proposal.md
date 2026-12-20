# Proposal: fix-car-notification-title-case

## Why

**Root cause.** The car-compact title change (`524af7691`, issue #1456) repointed the car hint's primary text in
`NavigationNotificationContentFormatter.stepText` (`app/src/main/java/com/naviveylin/service/NavigationNotificationContent.kt:183`)
from `ManoeuvreLabels.short` to `CarCompactLabels.cue`, but left
`NavigationNotificationBuilderTest.carContentUsesCarTextRolesAndManeuverIcon`
(`app/src/test/java/com/naviveylin/service/NavigationNotificationBuilderTest.kt:83`) asserting the retired short wording
`Turn left`. The formatter now returns the compact target `Hauptstrasse`, so `main` fails this one case.

**Evidence** ⊨:

- Red on the base commit: `app: NavigationNotificationBuilderTest` "carContentUsesCarTextRolesAndManeuverIcon" fails with
  `org.junit.ComparisonFailure: expected:<[Turn left]> but was:<[Hauptstrasse]>` — `tests=1 failures=1`
  (2026-12-20T11:38:48.176Z; `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
- Owning requirement: `auto-navigation-hints` — "Car hint content" (`openspec/specs/auto-navigation-hints/spec.md:64`):
  the car hint's primary text is the car-compact instruction (the target, or the short wording when the manoeuvre
  names no target), worded by `CarCompactLabels`.
- Owning guideline — "the car step keeps only what its icon cannot say": the rail-widget primary title carries
  only the target (`Hauptstrasse`), not the direction the icon already draws.

LOOP-ROUTE: guidelines/DesignCrossVariant.md §8a
- The item's reading (b) (change production so the title carries the direction again) is eliminated by the shipped
  spec and guideline; reading (a) — the stale assertion is updated to the compact cue its fixture produces — is the
  one the tree settles.

surface: 1 assertion site changed over 1 file, 0 cases added, 0 fixtures realigned — `tools/look.sh
'extender\.contentTitle|carContentUsesCarTextRolesAndManeuverIcon'` → `LOOK: 2 matches in 1 files`

## What Changes

- Update the car notification builder case's expected title from the retired phone short wording `Turn left` to the
  car-compact cue `Hauptstrasse` the fixture's left turn onto Hauptstrasse produces.
- Add the delta scenario that names this case as the car notification title's proof.

## Impact

- `app/src/test/java/com/naviveylin/service/NavigationNotificationBuilderTest.kt` — one assertion changed.
- `openspec/specs/auto-navigation-hints/spec.md` — one scenario added to the "Car hint content" requirement.
- No production code, resource or API change.
