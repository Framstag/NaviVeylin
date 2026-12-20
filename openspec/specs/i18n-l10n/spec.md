# i18n-l10n Specification

## Purpose

Makes every user-facing string in NaviVeylin translatable through the Android resource system, with English as the default locale and German fully supported, so the phone and Android Auto variants render in the device language with locale-correct number and unit formatting.

## Requirements

### Requirement: All user-facing text is translatable
Every user-facing string in every first-party module that renders user-facing text — including the `:app`, `:auto` and `:core` modules — SHALL be defined in Android string resources (`res/values/strings.xml`), never hardcoded in Kotlin. This includes button labels, titles, hints, placeholders, content descriptions, dialog text, menu entries, template titles, screen titles, notification-channel names, error messages, and count text. A shared module that composes user-facing text SHALL NOT own the wording: it SHALL take the display text (or a string resource reference) from its caller, so each surface supplies its own localized resource. Logcat-only debug output is exempt.

The build SHALL enforce this over every such module's Kotlin UI sources, not only over `:app`: `HardcodedText` lint for the XML and `TextView` paths, and a source scan that covers Compose, template builders and plain factory functions. A string whose text is assembled from values SHALL NOT be exempt from the scan when it also carries display words; only a string that consists solely of substituted values (e.g. a bare `"$zoomLevel"` or a separator-joined pair) is exempt.

#### Scenario: Phone UI shows no hardcoded text
- **WHEN** the `:app` module is built
- **THEN** the build SHALL fail if any user-facing string literal appears in its Kotlin UI code

#### Scenario: Auto UI shows no hardcoded text
- **WHEN** the `:auto` module is built
- **THEN** the build SHALL fail if any user-facing string literal appears in its Car App Library screen or template code

#### Scenario: Shared module owns no wording
- **WHEN** the `:core` module is built
- **THEN** the build SHALL fail if a user-facing string literal (e.g. a generic title) appears in its Kotlin code without being supplied by the caller

#### Scenario: Interpolated display text is not exempt
- **WHEN** a user-facing string is assembled from a literal carrying display words plus a substituted value (e.g. `"$count favorite"`)
- **THEN** the build SHALL fail, and the value SHALL be rendered through a plural resource instead

#### Scenario: Notification channel name is translatable
- **WHEN** the device locale is German and the notification settings list the app's channels
- **THEN** every channel name and description SHALL render in German

### Requirement: English is the default locale
The default `res/values/strings.xml` SHALL contain the complete English string set. When the device locale has no matching resource qualifier, the app SHALL display English.

#### Scenario: Unsupported device locale falls back to English
- **WHEN** the device locale is a language without a resource qualifier (e.g. Japanese)
- **THEN** all UI text SHALL render in English

#### Scenario: English device locale
- **WHEN** the device locale is English
- **THEN** all UI text SHALL render in English

### Requirement: German is fully supported
A `res/values-de/` resource set SHALL exist in the `:app`, `:auto` and `:core` modules with a complete German translation of every user-facing string and plural. German SHALL be used when the device locale is German.

#### Scenario: German device locale
- **WHEN** the device locale is German (de or de-AT, de-CH, de-DE)
- **THEN** all UI text in both the phone app and the Android Auto variant SHALL render in German

#### Scenario: German translation completeness
- **WHEN** the German resource set is validated against the English default
- **THEN** every string and plural key present in `values/` SHALL also exist in `values-de/` (no missing translations, no untranslated placeholders)

#### Scenario: German car favorites titles
- **WHEN** the device locale is German and the car favorites screen is open
- **THEN** the screen title and the starred-favorites screen title SHALL render in German, matching the phone's labels for the same concepts

### Requirement: Locale-aware number formatting
User-facing numeric values (distances, speeds, sizes) SHALL be formatted with the device locale, producing locale-correct decimal separators (e.g. "1,5 km" in German, "1.5 km" in English). No user-facing numeric formatting SHALL use `Locale.ROOT` or a fixed locale.

Coordinate strings are exempt from device-locale formatting: a latitude/longitude string is data, not display text. Every user-facing coordinate string SHALL use one locale-stable format — a `.` decimal separator, 5 decimal places, and the same separator between the two values on both surfaces — so a coordinate pair is never ambiguous when the device locale uses a comma as decimal separator. A coordinate input field SHALL still accept a typed `,` as decimal separator, so a user of a comma-decimal locale is not forced to retype a value in a foreign form.

#### Scenario: German decimal separator
- **WHEN** the device locale is German and a distance of 1.5 km is displayed
- **THEN** the text SHALL read "1,5 km"

#### Scenario: English decimal separator
- **WHEN** the device locale is English and a distance of 1.5 km is displayed
- **THEN** the text SHALL read "1.5 km"

#### Scenario: Coordinate string is locale-stable
- **WHEN** the device locale is German and a coordinate pair (latitude 51.51391, longitude 7.47434) is displayed
- **THEN** the text SHALL read "51.51391, 7.47434"
- **AND** the text SHALL NOT read "51,51391, 7,47434"

#### Scenario: Coordinate input accepts the locale decimal separator
- **WHEN** the device locale is German and the user types "51,51391" into a latitude field
- **THEN** the value SHALL be accepted as the latitude 51.51391

### Requirement: Units are localized resources
Unit suffixes ("km", "m", "MB", "m away") SHALL be defined as string resources so future locales can switch unit systems (e.g. miles). German SHALL use the same metric units as English.

#### Scenario: Unit string is a resource
- **WHEN** a distance or size is displayed
- **THEN** the unit suffix SHALL come from a string resource, not a Kotlin literal

### Requirement: Count-dependent strings use plurals
Strings whose form depends on a count (e.g. "1 result" vs "N results") SHALL use Android plural resources with correct forms for English and German. The count SHALL be passed to the resource as a format argument, so the number is formatted by the resource rather than concatenated in Kotlin.

#### Scenario: Singular count
- **WHEN** exactly one search result is displayed
- **THEN** the text SHALL use the singular form (English "1 result", German "1 Treffer")

#### Scenario: Plural count
- **WHEN** more than one search result is displayed
- **THEN** the text SHALL use the plural form (English "N results", German "N Treffer")

#### Scenario: Favorites group card shows a localized count
- **WHEN** the device locale is German and the favorites sheet shows a group card for a group holding 3 favorites
- **THEN** the card SHALL show the German plural form for that count (e.g. "3 Favoriten") and SHALL NOT show an English-shaped plural

#### Scenario: Counted text needs no plural in English only
- **WHEN** a count-dependent string is added
- **THEN** its English `one`/`other` forms SHALL exist in `values/` and its German forms in `values-de/`

### Requirement: Parameterized strings use format arguments
Strings with dynamic values SHALL use positional format arguments (`%1$s`, `%1$d`) so translators can reorder words for the target language.

#### Scenario: Parameterized string renders correctly
- **WHEN** a string with a format argument is displayed (e.g. search radius)
- **THEN** the argument SHALL be substituted at the position defined by the resource

### Requirement: POI category names are localized at the frontend
POI category names returned by libosmscout (hardcoded English in native code) SHALL be mapped to localized resource strings in the frontend. The native layer SHALL remain unchanged.

#### Scenario: German POI category
- **WHEN** the device locale is German and a POI category (e.g. fuel) is displayed
- **THEN** the category name SHALL render in German (e.g. "Tankstelle"), not the native English name

#### Scenario: Unknown category identifier
- **WHEN** the native layer returns a category identifier with no localized mapping
- **THEN** the app SHALL fall back to the English resource string for that category

### Requirement: Native-generated navigation text is localized at the frontend

Turn-by-turn guidance text SHALL be produced by the frontend from the route step model — the manoeuvre's kind,
move, roundabout exit ordinal and circulation direction, street name or ref, and way type — and resolved from
localized `:core` resources in the device language. The native layer SHALL NOT produce guidance text: it
publishes values only. No surface SHALL depend on an English string for a manoeuvre, and no native fallback
SHALL exist.

#### Scenario: German turn instruction on Android Auto
- **WHEN** the device locale is German and the next instruction is a left turn
- **THEN** the Android Auto host instruction panel SHALL show the German cue (e.g. "Links abbiegen"), not "Turn left"

#### Scenario: German turn instruction on phone
- **WHEN** the device locale is German and the next instruction is a left turn
- **THEN** the phone next-turn overlay SHALL show the German instruction (e.g. "Links abbiegen"), not "Turn left"

#### Scenario: German roundabout exit
- **WHEN** the device locale is German and the next instruction leaves a roundabout at exit 3
- **THEN** the instruction SHALL render the exit count in German (e.g. "Ausfahrt 3"), not "Exit 3"

#### Scenario: German motorway maneuver
- **WHEN** the device locale is German and the next instruction is a motorway change or leave
- **THEN** the instruction SHALL render in German (e.g. "Links halten", "Autobahn verlassen"), not "Keep left" / "Leave motorway"

#### Scenario: Unknown turn type falls back to native text
- **WHEN** the step ahead carries a manoeuvre the localizer has no wording for
- **THEN** the app SHALL display the localized neutral turn wording rather than an empty string
- **AND** SHALL NOT display a native English text, because the native layer publishes none

#### Scenario: English device locale
- **WHEN** the device locale is English
- **THEN** turn instructions SHALL render in English (unchanged behavior)

### Requirement: Phone and Auto label parity
The phone app and the Android Auto variant SHALL use the same string resources for shared concepts (menu entries, actions, titles), so labels match across variants in every supported locale. A wording used by both surfaces SHALL have exactly one resource home; a surface SHALL NOT keep a Kotlin copy of wording another surface already ships as a resource.

#### Scenario: Shared label parity
- **WHEN** the device locale is German and the same action exists in both the phone app and the Auto variant (e.g. "Favorites")
- **THEN** both variants SHALL display the identical German label

#### Scenario: Shared wording has one home
- **WHEN** the phone and the car display the same concept text (e.g. a neutral navigation title)
- **THEN** both SHALL resolve it from the same resource, with no duplicated Kotlin literal on either surface

### Requirement: Diagnostics UI text is translated
User-facing diagnostics and session-log UI (dialog titles, buttons, empty states) SHALL be translated like any other UI text. Logcat-only debug messages SHALL remain untranslated.

#### Scenario: German diagnostics dialog
- **WHEN** the device locale is German and the diagnostics dialog is opened
- **THEN** the dialog title, buttons, and empty-state text SHALL render in German

### Requirement: RTL readiness
The app SHALL keep `android:supportsRtl="true"` and SHALL not introduce layout assumptions that break under right-to-left locales, so future RTL languages (e.g. Arabic) can be added without layout rework.

#### Scenario: RTL flag present
- **WHEN** the merged manifest is inspected
- **THEN** `android:supportsRtl` SHALL be `true`

### Requirement: A failure from native code is worded by the surface

A failure originating in native code SHALL reach a surface as an identifier, never as user-facing text.
The surface SHALL render the message from its own string resources in the device language, and native code
SHALL NOT supply the user-facing wording of a failure.

#### Scenario: A native failure renders in the device language
- **WHEN** a native component fails and the device locale is German
- **THEN** the message the user reads SHALL be the German string resource for that failure
- **AND** it SHALL NOT be a sentence produced in native code

#### Scenario: No native prose reaches a text position
- **WHEN** the modules that render user-facing text are built
- **THEN** no user-facing text position SHALL hold a string that originated in native code
- **AND** every such position SHALL resolve to a string resource of the surface that renders it

#### Scenario: An unknown failure identifier still has wording
- **WHEN** a failure arrives with an identifier the surface does not know
- **THEN** the surface SHALL show the string resource for an unspecified failure
- **AND** it SHALL NOT show the identifier itself

### Requirement: The scan covers display text assigned to a rendered field

The hardcoded-string scan SHALL treat as a text position, in every module it scans, any assignment whose
field or parameter name ends in a display word (`text`, `title`, `label`, `description`, `hint`,
`placeholder`, `message`, `error`) and the message argument of a report call (`reportError(`), so display
text that reaches a surface through a rendered state field or a report is a violation like a Compose text
position is. A field whose name ends in no display word SHALL NOT become a text position, and a position
that begins inside an already-open string literal SHALL NOT be treated as a text position. The scan is
line-based: a position and its literal SHALL share a line, so a sentence that begins on the next line of an
assignment or of a report call is outside the scan's coverage.

#### Scenario: A rendered state field is a text position

- **WHEN** a Kotlin source assigns a display sentence to a field whose name ends in a display word, in a
  module the scan covers (`error = "Could not open map database"`)
- **THEN** the scan reports the literal, so the build fails
- **Case**: `HardcodedStringScannerTest.stateFieldIsFlagged`

#### Scenario: A qualified rendered field is a text position

- **WHEN** the field name carries a qualifier (`snackbarMessage = "…"`, `poiSearchError = "…"`)
- **THEN** the scan reports the literal
- **Case**: `HardcodedStringScannerTest.prefixedStateFieldIsFlagged`

#### Scenario: A report call's message is a text position

- **WHEN** a Kotlin source passes a display sentence as the first argument of `reportError(`
- **THEN** the scan reports the literal
- **Case**: `HardcodedStringScannerTest.reportCallMessageIsFlagged`

#### Scenario: A position inside an open string literal is not a text position

- **WHEN** a display word appears inside an already-open string literal on the line (`" labelHint=" + …`,
  a diagnostics message rather than an assignment)
- **THEN** the scan reports nothing, because no position begins there
- **Case**: `HardcodedStringScannerTest.aPositionInsideALiteralIsNotAnAssignment`

#### Scenario: A log payload field is not a text position

- **WHEN** a literal is assigned to a field whose name is not a display word (`detail = "avail=512MB …"`,
  the diagnostics log's payload)
- **THEN** the scan reports nothing, because logcat-only wording is exempt
- **Case**: `HardcodedStringScannerTest.logPayloadFieldIsNotFlagged`

### Requirement: Log and diagnostic numbers are locale-independent

The numeric fields of a log or diagnostic line SHALL be formatted with a fixed locale, never the device
locale, so the same state prints the same line on every install. The phone formats them with `Locale.US`,
the Android Auto variant with `Locale.ROOT`; the car's own line is owned by `auto-diagnostics`.

#### Scenario: A phone line on a decimal-comma locale

- **WHEN** the device locale is German and the phone writes a `follow`, GPS-fix, auto-zoom or re-center line
- **THEN** every number in the line SHALL print with a `.` decimal separator
- **AND** the line SHALL be byte-identical to the one the same state writes on a dot locale
- **Case**: `DiagnosticLineLocaleTest.theGpsFixLineKeepsItsNumbersOnADecimalCommaLocale`
- **Case**: `DiagnosticLineLocaleTest.theFollowLineKeepsItsNumbersOnADecimalCommaLocale`
- **Case**: `MapCanvasViewModelBrowseReCenterTest.theReCenterEvidenceLineKeepsItsNumbersOnADecimalCommaLocale`

#### Scenario: A displayed number keeps the device locale

- **WHEN** the same German install displays a distance or a size
- **THEN** the displayed number SHALL keep its German decimal separator, because it is display text and not
  evidence

### Requirement: Native description labels are localized at the frontend

The section names, subsection names and label keys that the native description service publishes SHALL be rendered
from the string resources of the surface that shows the row, in the device language. The mapping SHALL be keyed on
the key's value — the only form that crosses the boundary — and the wording SHALL live in the surface's own module,
never in a shared one. Every mapped key SHALL carry a German translation, and a key the table does not carry SHALL
render as that key.

#### Scenario: A German device reads the German words

- **WHEN** the device locale is German and the details dialog shows a section header, a subsection header and a label
  row whose keys are `Contact`, `Lanes` and `MaxSpeed`
- **THEN** the rows SHALL read `Kontakt`, `Spuren` and `Höchstgeschwindigkeit:` and SHALL NOT read `Contact`,
  `Lanes` or `MaxSpeed:`
- **Case**: `LocationDetailsDialogComposeTest.germanDeviceTranslatesDescriptionSectionsAndLabels`

#### Scenario: An English device keeps the native words

- **WHEN** the device locale is English and the details dialog shows the `Contact` rows
- **THEN** the section header SHALL read `Contact` and the label rows `Phone:` and `Website:` — the English value of
  a mapped key is the key itself, so the English rendering is unchanged
- **Case**: `LocationDetailsDialogComposeTest.englishDeviceKeepsTheNativeDescriptionWords` (asserts the
  `Contact` header and the `Phone:` and `Website:` label rows under the default locale; a row's click behaviour is
  its own scenario's — `phoneValueOpensTheDialer` for a `tel:` value, `websiteValueStartsTheBrowser` for an
  `http`/`https` value — and is not claimed here)

#### Scenario: A key the table does not carry

- **WHEN** the native layer emits a description entry whose section or label key the surface has no resource for
- **THEN** the row SHALL render that key verbatim, the entry SHALL still be shown, and the dialog SHALL NOT show an
  empty label or fail
- **Case**: `LocationDetailsDialogComposeTest.anUnmappedDescriptionKeyKeepsTheNativeKey`

#### Scenario: Every mapped key has a German translation

- **WHEN** the German resource set is validated against the English default
- **THEN** every `description_label_*` key of `values/` SHALL exist in `values-de/`
- **Case**: `app: GermanTranslationCompletenessTest.everyEnglishStringHasGermanTranslation`

### Requirement: An object type is shown by its description, in the device language

A surface that shows a location's, a point of interest's or a candidate's object type SHALL show the type's description as the client resolved it, and SHALL fall back to the technical type name only when the database carries no description in the device language and none in English. The description SHALL be asked for in the device language when the native client is built.

#### Scenario: The client asks for the device language

- **WHEN** the native client is built on a device whose locale is German
- **THEN** the client's description language SHALL be German, not the builder's English default
- **Case**: `app: MapDownloadModuleClientConfigTest.carriesTheDescriptionLanguageToTheBuilder`

#### Scenario: A description replaces the technical name

- **WHEN** an entry carries `objectTypeDescription = "Restaurant"` and `objectTypeName = "amenity_restaurant"`
- **THEN** the type text SHALL be "Restaurant"
- **AND** it SHALL NOT be the identifier
- **Case**: `core: TypeLabelTest.theDescriptionWinsOverTheTypeName`

#### Scenario: An entry without a description keeps the technical name

- **WHEN** an entry carries an `objectTypeName` and an empty or blank description
- **THEN** the type text SHALL be the technical name
- **Case**: `core: TypeLabelTest.anEmptyDescriptionFallsBackToTheTypeName`

#### Scenario: A point-of-interest row states its type by the description

- **WHEN** a POI result carries `objectTypeDescription = "Hotel"` and `objectType = "tourism_hotel"`
- **THEN** the type part of its row SHALL be "Hotel"
- **Case**: `core: PoiRowTextTest.aPoiTypeRowNamesTheTypeByItsDescription`

#### Scenario: A candidate's type is its description

- **WHEN** a candidate carries `objectTypeDescription = "Hotel"` and `objectTypeName = "tourism_hotel"`
- **THEN** the candidate row's type SHALL be "Hotel"
- **Case**: `auto: CandidatePickerScreenTest.candidateTypeFromObjectTypeDescription`
