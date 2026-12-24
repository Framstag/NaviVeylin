# Delta — the car instruction repeats the manoeuvre its icon already draws

## MODIFIED Requirements

### Requirement: Shared resources for phone and Auto

The instruction strings SHALL live in the `:core` module resources so the phone app and the Android Auto
variant resolve them from one place for every locale. The phone wording SHALL be the same in both variants;
the car's compact wording (`CarCompactLabels`) SHALL use its own `:core` keys (`nav_car_passing`,
`nav_car_destination`, `nav_car_target_destination`) beside the phone's so `ManoeuvreLabels` stays unchanged.

#### Scenario: Same German string on phone and Auto

- **WHEN** the device locale is German
- **THEN** the phone wording SHALL render the same German instruction text on the phone overlay and the Auto
  variant, and the car compact wording SHALL resolve its own German `:core` strings
- **Case**: `core: ManeuverLabelTest` "a motorway change carries the signposted destination"

#### Scenario: German translation completeness

- **WHEN** the `:core` German resource set is validated against the English default
- **THEN** every instruction string key present in `values/strings.xml` SHALL also exist in `values-de/strings.xml`
- **Case**: `core: GermanTranslationCompletenessTest` "everyEnglishStringHasGermanTranslation"

## ADDED Requirements

### Requirement: The car compact wording is a separate `:core` resource set

The car's compact wording SHALL use its own `:core` string resource keys beside the phone's. English SHALL
word the passing clause `pass <place>` and German `an <place> vorbei`; a signposted destination SHALL use a
plain `→` arrow (`A8 → München`, `→ München`); a roundabout exit that names a target SHALL drop its ordinal
and one naming no target SHALL keep `Exit 3`.

#### Scenario: Car passing clause in English and German

- **WHEN** the car compact wording adds a passing clause
- **THEN** English SHALL read `pass <place>` and German `an <place> vorbei`
- **Case**: `core: CarCompactLabelsTest` "a passing clause is pass in English and an vorbei in German"

#### Scenario: Car destination uses a plain arrow

- **WHEN** a motorway manoeuvre carries a target and a signposted destination
- **THEN** the car compact wording SHALL read `A8 → München`
- **Case**: `core: CarCompactLabelsTest` "a motorway target and signposted destination use a plain arrow"

#### Scenario: Car roundabout exit ordinal

- **WHEN** a roundabout exit names a target and an ordinal
- **THEN** the car cue SHALL drop the ordinal; with no target it SHALL read `Exit 3`
- **Case**: `core: CarCompactLabelsTest` "a roundabout exit with a target drops the ordinal and without one keeps it"

#### Scenario: Phone wording stays unchanged

- **WHEN** the same manoeuvres are worded for the phone beside the car compact wording
- **THEN** the phone wording SHALL stay byte-identical (`Turn left into Hauptstrasse`)
- **Case**: `app: CarHintContentTest` "thePhoneWordingIsUnchangedWhileTheCarTitleIsCompact"
