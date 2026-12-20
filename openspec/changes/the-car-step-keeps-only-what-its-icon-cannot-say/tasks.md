# Tasks — The car instruction repeats the manoeuvre its icon already draws

## 1. The work

- [x] 1.1 Add the car-compact `:core` wording helper `CarCompactLabels` and its English/German resource keys.
- [x] 1.2 Route the car instruction cue, road, route-description rows and car hint through it.
- [x] 1.3 Update `guidelines/DesignCrossVariant.md` §8a and `guidelines/UI.md` §6.

## 2. The cases

- [x] 2.1 Car compact wording cases (English/German passing, arrow, ordinal): `core: CarCompactLabelsTest`.
- [x] 2.2 Auto instruction cue, motorway destination, roundabout and route-row cases:
  `auto: NavigationTemplateMapperTest`, `auto: RouteDescriptionScreenTest`, `auto: NavigationTripTest`,
  `auto: NavigationManagerControllerTripTest`.
- [x] 2.3 Car hint and phone-unchanged cases: `app: CarHintContentTest`, `app: GuidancePlaceHintTest`.
- [x] 2.4 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [x] 3.1 The guideline that owns the rule states it.
- [x] 3.2 `openspec validate the-car-step-keeps-only-what-its-icon-cannot-say --strict` passes.

## Evidence

Red on HEAD (before the change; XMLs in `evidence/`):

- `app: CarHintContentTest` — red-on-HEAD-car-hint-content.xml tests=12 failures=3 (2026-12-20T02:19:44.546Z)
- `auto: NavigationTemplateMapperTest` — red-on-HEAD-navigation-template-mapper.xml tests=82 failures=3 (2026-12-20T02:19:55.361Z)
- `auto: RouteDescriptionScreenTest` — red-on-HEAD-route-description-screen.xml tests=9 failures=1 (2026-12-20T02:20:09.410Z)

After the change (focused runs; XMLs in `evidence/`):

- `core: CarCompactLabelsTest` — after-change-car-compact-labels.xml tests=6 failures=0
- `core: ManeuverLabelTest` — after-change-manoeuvre-label.xml tests=20 failures=0
- `core: GermanTranslationCompletenessTest` — after-change-german-translations.xml tests=1 failures=0
- `auto: NavigationTemplateMapperTest` — after-change-navigation-template-mapper.xml tests=82 failures=0
- `auto: NavigationTripTest` — after-change-navigation-trip.xml tests=26 failures=0
- `auto: NavigationManagerControllerTripTest` — after-change-manager-controller-trip.xml tests=9 failures=0
- `auto: RouteDescriptionScreenTest` — after-change-route-description-screen.xml tests=9 failures=0
- `app: CarHintContentTest` — after-change-car-hint-content.xml tests=12 failures=0
- `app: GuidancePlaceHintTest` — after-change-guidance-place-hint.xml tests=2 failures=0

Revert-check: with `ManoeuvreLabel.CAR_PASSING` mapped to `R.string.nav_passing` instead of
`R.string.nav_car_passing`, `core: CarCompactLabelsTest` "a passing clause is pass in English and an vorbei in
German" failed (`mutation-1456.log`, BUILD FAILED); the line was restored byte-for-byte and the case passed again
(`focused-cases-core.log`).
