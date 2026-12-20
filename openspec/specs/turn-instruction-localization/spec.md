# turn-instruction-localization Specification

## Purpose

Localizes turn-by-turn instruction text for the phone UI and Android Auto by building display text in the frontend from the route step model's own values — the manoeuvre's kind, its move, its roundabout exit ordinal and circulation direction, its street name or ref, and its way type — through Android string resources, with English as the default and German fully supported. The native layer publishes values only: it produces no guidance text for any manoeuvre, so there is no description string for a surface to relay (change `retire-instruction-prose`).

## Requirements

### Requirement: Instruction text is rebuilt from structured fields

The display text for a navigation instruction SHALL be built from the manoeuvre the route step describes — its
kind, its move, its roundabout exit ordinal and circulation direction, its street name or ref, and its way type
— through localized `:core` resources. No native description string SHALL be read, because the native layer no
longer produces guidance text for any manoeuvre.

#### Scenario: Left turn short description
- **WHEN** the step ahead is a left turn
- **THEN** the short description SHALL be the localized "turn left" string (English "Turn left", German "Links abbiegen")

#### Scenario: Turn description includes street
- **WHEN** the step ahead is a left turn onto a street with a name
- **THEN** the full description SHALL be the localized short description joined with the street name (English "Turn left into Hauptstrasse", German "Links abbiegen in Hauptstraße")

#### Scenario: No street name
- **WHEN** the step ahead carries no street name
- **THEN** the full description SHALL equal the localized short description

### Requirement: All native instruction kinds are covered

The localizer SHALL word every manoeuvre kind the route step model carries: the start, the arrival, the seven
turn moves, roundabout enter, roundabout leave with its exit ordinal, motorway enter, motorway change and
motorway leave. A motorway change and a motorway leave SHALL be recognized by the step's kind, never by matching
words in a description, and their wording SHALL follow the move the step reports.

#### Scenario: Start instruction

- **WHEN** the step is the route's start
- **THEN** the short description SHALL be the localized start string (English "Start", German "Start")

#### Scenario: Destination reached

- **WHEN** the step is the route's arrival
- **THEN** the short description SHALL be the localized arrival string (English "Arrive", German "Ankunft")

#### Scenario: Roundabout enter

- **WHEN** the step enters a roundabout
- **THEN** the short description SHALL be the localized roundabout string (English "Roundabout", German "Kreisverkehr")

#### Scenario: Roundabout leave with exit count

- **WHEN** the step leaves the roundabout at exit 3
- **THEN** the short description SHALL be the localized exit string with the count (English "Exit 3", German "Ausfahrt 3")
- **Case**: `core: ManeuverLabelTest` "a roundabout leave names its ordinal"

#### Scenario: Roundabout leave with no exit count

- **WHEN** the step leaves a roundabout and carries no exit ordinal
- **THEN** the short description SHALL still be produced, and SHALL NOT be empty or carry an invented number
- **Case**: `core: ManeuverLabelTest` "a roundabout leave without an ordinal does not invent one"

#### Scenario: Motorway enter

- **WHEN** the step enters a motorway
- **THEN** the short description SHALL be the localized enter-motorway string (English "Enter motorway", German "Autobahn auffahren")

#### Scenario: Motorway change

- **WHEN** the step keeps left onto another motorway
- **THEN** the short description SHALL be the localized keep string (English "Keep left", German "Links halten")
- **AND** it SHALL be chosen from the step's kind and move, not from any published text
- **Case**: `core: ManeuverLabelTest` "a motorway change is worded as a keep onto the next motorway"

#### Scenario: Motorway leave

- **WHEN** the step leaves a motorway
- **THEN** the short description SHALL be the localized leave-motorway string (English "Leave motorway", German "Autobahn verlassen")
- **AND** it SHALL be chosen from the step's kind, not from any published text
- **Case**: `core: ManeuverLabelTest` "a motorway manoeuvre without a destination keeps today's wording"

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

### Requirement: Route analysis rows are localized from the step model

The route analysis rows SHALL resolve their text from the route's step model through `:core` resources, in the
device language, for every manoeuvre kind the step model carries — the start, the arrival, the seven turn
moves, roundabout enter and leave, motorway enter, change and leave, and a street-name change. The rows SHALL
NOT display a native description string, and SHALL NOT decide their icon by matching prose.

#### Scenario: A German row names the manoeuvre in German

- **WHEN** the device locale is German and a route's row describes a left turn into a street
- **THEN** the row SHALL read as the German "links abbiegen" wording plus the street
- **AND** SHALL NOT read as the native English text
- **Case**: `app: RoutePanelLocalizedRowsTest` "a German left turn row is localized"

#### Scenario: A motorway change is worded as one

- **WHEN** a row describes keeping left onto another motorway
- **THEN** the row SHALL read as the localized motorway-change wording
- **AND** SHALL NOT read as a plain left turn
- **Case**: `app: RoutePanelLocalizedRowsTest` "a motorway change row is not a plain turn"

#### Scenario: The row icon follows the manoeuvre, not the text

- **WHEN** a row's icon is chosen
- **THEN** it SHALL be chosen from the step's manoeuvre kind and move
- **AND** SHALL NOT be chosen by matching the row's text
- **Case**: `app: RoutePanelLocalizedRowsTest` "the row icon follows the step kind"

### Requirement: A motorway manoeuvre names the signposted destination

For a manoeuvre that enters, changes or leaves a motorway, the wording of the way it leads onto SHALL carry the
step's signposted destination beside the motorway's name or reference. A manoeuvre that leads onto nothing but
its sign SHALL word `towards <destination>`. A record that repeats what the manoeuvre leads onto SHALL add no
clause. A step with no destination record SHALL keep today's wording.

#### Scenario: A motorway change carries the signposted destination

- **WHEN** the step ahead is a motorway change onto the A8 whose signposted destination is "München"
- **THEN** the wording of the way it leads onto SHALL be the motorway's reference and the destination
  ("A8 Richtung München" in German, "A8 towards München" in English)
- **AND** the destination SHALL be read from the step's own destination record, never parsed out of other text
- **Case**: `core: ManeuverLabelTest` "a motorway change carries the signposted destination"

#### Scenario: A motorway entry carries the signposted destination

- **WHEN** the step ahead enters a motorway onto the A8 whose signposted destination is "München"
- **THEN** the wording of the way it leads onto SHALL carry the reference and the destination
- **Case**: `core: ManeuverLabelTest` "a motorway entry carries the signposted destination"

#### Scenario: A motorway leave carries the signposted destination beside the street it leads onto

- **WHEN** the step ahead leaves a motorway onto a street whose signposted destination is "Essen-Zentrum"
- **THEN** the wording of the way it leads onto SHALL carry the street and the destination
  ("Kruppstraße towards Essen-Zentrum")
- **AND** the manoeuvre's own instruction SHALL stay the manoeuvre alone ("Leave motorway")
- **Case**: `core: ManeuverLabelTest` "a motorway leave carries the signposted destination beside the street it
  leads onto"

#### Scenario: A motorway leave that names nothing but its sign

- **WHEN** the step ahead leaves a motorway, names no street, and carries the signposted destination
  "Dortmund-Schüren"
- **THEN** the wording of the way it leads onto SHALL be "towards Dortmund-Schüren", never the bare place name
- **AND** the instruction SHALL read "Leave motorway towards Dortmund-Schüren"
  ("Autobahn verlassen Richtung Dortmund-Schüren" in German), never "onto towards"
- **Case**: `core: ManeuverLabelTest` "a motorway leave that names nothing but its sign words the sign"

#### Scenario: A destination that repeats the target adds no clause

- **WHEN** a motorway manoeuvre's destination record equals the reference it leads onto ("A 45")
- **THEN** the wording SHALL be that reference alone, never "A 45 towards A 45"
- **Case**: `core: ManeuverLabelTest` "a destination that repeats the target adds no towards clause"

#### Scenario: A motorway manoeuvre without a destination record

- **WHEN** the step ahead enters or changes a motorway and carries no destination record
- **THEN** the wording SHALL be exactly the wording the step produces today, with no placeholder, no empty
  "towards" clause and no invented destination
- **Case**: `core: ManeuverLabelTest` "a motorway change without a destination keeps today's wording"

#### Scenario: A destination with several signposted values

- **WHEN** the step's destination record reads "München;Garmisch-Partenkirchen"
- **THEN** the manoeuvre SHALL carry the first signposted value only
- **AND** the second value SHALL NOT be truncated into a partial word
- **Case**: `core: ManeuverFromStepTest` "the manoeuvre carries the first segment of a multi-value destination"

#### Scenario: A destination record on a manoeuvre that is not a motorway manoeuvre

- **WHEN** a plain turn's step carries a destination record
- **THEN** the turn's wording SHALL NOT gain a destination clause
- **AND** the value SHALL remain on the manoeuvre, unrendered
- **Case**: `core: ManeuverLabelTest` "a plain turn does not show a destination record it carries"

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
