# Design: fix-car-notification-title-case

## Root cause

Commit `524af7691` (issue #1456) routed the car hint title through `CarCompactLabels.cue`
(`app/src/main/java/com/naviveylin/service/NavigationNotificationContent.kt:183`), so a left turn onto
`Hauptstrasse` now yields the compact cue `Hauptstrasse` as the notification title. The older notification builder
case at `app/src/test/java/com/naviveylin/service/NavigationNotificationBuilderTest.kt:83` still asserted the phone
short wording `Turn left`, leaving `main` red with one failed case.

## The single fix

Change the stale assertion in `carContentUsesCarTextRolesAndManeuverIcon` to expect `Hauptstrasse`, the compact cue
the case's own `TurnType.LEFT` / street `Hauptstrasse` fixture produces. No production code changes: the behaviour
is already specified and covered by `CarHintContentTest.instructionIsThePrimaryCarText` and
`CarCompactLabelsTest`.

## Alternatives eliminated

- Changing production so the title returns `Turn left` was eliminated by the shipped spec
  `auto-navigation-hints` — "Car hint content" (primary text SHALL be the car-compact instruction) and
  `guidelines/DesignCrossVariant.md` §8a ("the car step keeps only what its icon cannot say"). It would reverse the
  recorded decision of issue #1456.
- Choosing a fixture whose cue is not the street name was eliminated because the compact cue's target *is* the
  street name (`CarCompactLabels.target` returns `manoeuvre.displayName`), and the shipped cases assert exactly
  `Hauptstrasse` for this fixture; the fixture is the real-world left turn the case already describes.

## Blast radius

One test file (`app/src/test/java/com/naviveylin/service/NavigationNotificationBuilderTest.kt`, one assertion) and
the delta spec of `auto-navigation-hints` (one added scenario naming that case). The owning guideline section already
states the rule, so it owes no edit.

## Rollback

Revert the one test assertion and the spec delta; no production or stored data is touched.
