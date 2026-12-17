# dark-mode Specification

## Purpose

Lets the user control whether the app uses dark presentation — dark UI controls and a dark map style sheet — with automatic switching based on the environment (system night mode today, car dimming later).

## Requirements

### Requirement: Three-state dark mode preference

The system SHALL expose a dark mode preference with exactly three states: **On**, **Off**, and **Automatic**. The preference SHALL default to **Automatic** and SHALL be persisted across app restarts.

#### Scenario: Default preference is automatic

- **WHEN** a user installs and launches the app without changing settings
- **THEN** the dark mode preference is **Automatic**

#### Scenario: Preference persists across restarts

- **WHEN** a user sets the preference to **On** and restarts the app
- **THEN** the preference is still **On** and the app starts in dark presentation

#### Scenario: Old settings files remain valid

- **WHEN** a user upgrades from a version whose persisted settings contain no dark mode field
- **THEN** the preference defaults to **Automatic** and no other settings are lost

### Requirement: Automatic mode follows environment dimming

When the preference is **Automatic**, the system SHALL resolve dark presentation from the environment. The system SHALL use the system night mode as the default environment signal. The system SHALL support additional environment signal sources (such as car environment dimming or the ambient light sensor) behind a single resolution path without changing user-visible behavior. When the ambient light sensor option is enabled, the system SHALL use the sensor's light/dark classification as the environment signal instead of the system night mode.

#### Scenario: System night mode active resolves dark

- **WHEN** the preference is **Automatic**, the ambient light sensor option is disabled, and the system night mode is active
- **THEN** dark presentation is active

#### Scenario: System night mode inactive resolves light

- **WHEN** the preference is **Automatic**, the ambient light sensor option is disabled, and the system night mode is inactive
- **THEN** dark presentation is inactive

#### Scenario: Sensor dark resolves dark

- **WHEN** the preference is **Automatic**, the ambient light sensor option is enabled, and the sensor classifies the surroundings as dark
- **THEN** dark presentation is active

#### Scenario: Sensor light resolves light

- **WHEN** the preference is **Automatic**, the ambient light sensor option is enabled, and the sensor classifies the surroundings as light
- **THEN** dark presentation is inactive

#### Scenario: Environment signal changes while app is running

- **WHEN** the preference is **Automatic** and the active environment signal changes (system night mode or sensor classification)
- **THEN** the app applies the new presentation without requiring a restart

#### Scenario: Sensor unavailable falls back to system

- **WHEN** the ambient light sensor option is enabled but no light sensor exists on the device
- **THEN** the system night mode is used as the environment signal

### Requirement: Dark presentation applies to UI controls

When dark presentation is active, the system SHALL render all app controls (buttons, sheets, menus, dialogs) with the dark color scheme. When it is inactive, the system SHALL render them with the light color scheme. A control that carries status through a fixed hue family (for example the compass GPS-fix fill) SHALL dim in dark presentation by using a dark tone of its own hue family instead of the Material dark scheme's role for that hue, and SHALL NOT keep a light-tone status fill while dark presentation is active.

#### Scenario: Controls darken in dark presentation

- **WHEN** dark presentation becomes active while the user is on the map screen
- **THEN** all visible app controls are rendered with the dark color scheme

#### Scenario: Controls lighten back

- **WHEN** dark presentation becomes inactive
- **THEN** all visible app controls are rendered with the light color scheme

#### Scenario: Status-carrying control dims with its own palette

- **WHEN** dark presentation becomes active and a control shows status through a fixed hue family
- **THEN** that control SHALL switch to a dark tone of its hue family
- **AND** no light-tone status fill SHALL remain visible

#### Scenario: Status stays recognizable in both presentations

- **WHEN** a status-carrying control is rendered in either presentation
- **THEN** the status SHALL remain distinguishable from the other states of the same control
- **AND** any text or symbol drawn on the status color SHALL remain readable against it

### Requirement: Dark presentation applies to map rendering

When dark presentation is active, the system SHALL render the map using the style sheet's dark variant (the `daylight` flag unset). When it is inactive, the system SHALL render the map using the daylight variant. A change in presentation SHALL reload the map style and re-render the visible map without user interaction, and SHALL NOT show cached tiles or patterns from the previous variant.

#### Scenario: Map renders dark in dark presentation

- **WHEN** dark presentation becomes active with a map loaded
- **THEN** the visible map is re-rendered using the dark style sheet variant and shows no light-variant tiles

#### Scenario: Map renders light after switching back

- **WHEN** dark presentation becomes inactive
- **THEN** the visible map is re-rendered using the daylight style sheet variant and shows no dark-variant tiles

#### Scenario: Map darkens from the start

- **WHEN** a map database is opened while dark presentation is active
- **THEN** the first render uses the dark style sheet variant

### Requirement: Manual dark mode control

The system SHALL allow the user to change the dark mode preference via the settings control, which offers all three states (On, Off, Automatic). Changing the preference SHALL apply immediately to controls and map.

#### Scenario: Settings control switches to On

- **WHEN** the user sets the preference to **On** in settings
- **THEN** the preference is **On** and dark presentation is applied immediately

#### Scenario: Settings control switches to Off

- **WHEN** the user sets the preference to **Off** in settings
- **THEN** the preference is **Off** and dark presentation is applied immediately

#### Scenario: Settings control switches to Automatic

- **WHEN** the user sets the preference to **Automatic** in settings
- **THEN** the preference is **Automatic** and dark presentation follows the environment

### Requirement: Ambient light sensor option

The system SHALL expose a persisted setting that controls the ambient light sensor as the environment signal for **Automatic** mode with exactly four states: **Off**, **High**, **Medium**, **Low**. **Off** disables the sensor (the system night mode remains the environment signal); **High**, **Medium**, **Low** enable the sensor at increasing levels of caution — **High** enters dark least reluctantly (current behavior), **Medium** and **Low** require progressively darker surroundings to enter dark and progressively brighter surroundings to leave it. The setting SHALL default to **Off** and SHALL apply immediately when changed. The sensor SHALL classify the surroundings with hysteresis (a lower threshold to enter dark, a higher threshold to leave it) and SHALL debounce rapid changes so the presentation does not flap near the threshold. Sensor reading SHALL only be active when the preference is **Automatic** and the sensitivity is not **Off**.

#### Scenario: Option defaults to disabled

- **WHEN** a user installs and launches the app without changing settings
- **THEN** the ambient light sensor sensitivity is **Off** (the option is disabled) and **Automatic** mode follows the system night mode

#### Scenario: Option persists across restarts

- **WHEN** a user sets a sensitivity level and restarts the app
- **THEN** the sensitivity is still set to that level

#### Scenario: Toggle applies immediately

- **WHEN** the user changes the sensitivity while the preference is **Automatic**
- **THEN** the environment signal switches to the sensor classification with the new level's thresholds immediately

#### Scenario: No flapping near the threshold

- **WHEN** the ambient light hovers around the dark threshold for the current sensitivity level
- **THEN** the presentation does not alternate repeatedly between dark and light

#### Scenario: Old settings files remain valid

- **WHEN** a user upgrades from a version whose persisted settings store the ambient light option as a boolean
- **THEN** an enabled boolean maps to **High**, a disabled or missing value maps to **Off**, and no other settings are lost

#### Scenario: Higher sensitivity enters dark earlier

- **WHEN** the sensitivity is **High** and the surroundings dim
- **THEN** dark presentation becomes active at a higher light level than it would under **Medium** or **Low**

#### Scenario: Lower sensitivity is more reluctant to enter dark

- **WHEN** the sensitivity is **Low** and the surroundings dim moderately
- **THEN** dark presentation remains inactive while **High** would have activated it, and only activates when the surroundings are markedly darker

#### Scenario: Off disables the sensor

- **WHEN** the sensitivity is **Off** and the surroundings are dark
- **THEN** dark presentation does not follow the ambient light sensor; it follows the system night mode

#### Scenario: Higher sensitivity still requires meaningful darkness

- **WHEN** the sensitivity is **High** and the surroundings are clearly lit
- **THEN** dark presentation does not activate

### Requirement: Android Auto template chrome is host-owned and host-themed

On Android Auto (projection and Android Automotive OS), the system SHALL NOT theme, color, or otherwise override the host-rendered template chrome (menu, dialog, list, and panel backgrounds; navigation banner; ETA card; headers). Template chrome day/night SHALL follow the host's own display theme control (`Android Auto > Settings > Display > Theme`, or the head-unit/AAOS system theme), which the app cannot influence. App-side color control SHALL be limited to the app-drawn map surface (the `daylight` stylesheet flag driven by the host's day/night state) and, optionally, per-element custom colors on `Action` elements (`CarColor.createCustom(light, dark)`).

#### Scenario: Host chrome switches theme without app code

- **WHEN** the host display theme is set to **Light** (or the head unit reports a light automotive theme)
- **THEN** the host renders template chrome (menus, dialogs, lists, panels, navigation banner) in a light scheme with no app-side change

#### Scenario: Host chrome stays dark

- **WHEN** the host display theme is set to **Dark** (or the head unit's Automotive App Host theme is dark-pinned)
- **THEN** template chrome remains dark regardless of any app-side attempt, and the app SHALL rely on the host setting (or host rollout) instead of overriding

#### Scenario: Map surface still switches independently

- **WHEN** the carrier host reports day state (e.g., `onCarConfigurationChanged` with night UI mode unset)
- **THEN** the app-drawn map surface SHALL render the daylight stylesheet variant (daylight flag set) even while chrome follows the host theme

#### Scenario: Day/night preference does not leak into host chrome

- **WHEN** the user changes the app's dark mode preference (On / Off / Automatic)
- **THEN** only the app-drawn surface and app controls are affected; host template chrome is unchanged

### Requirement: A user change outranks an in-flight settings read

The dark-mode state SHALL carry a preference or an ambient-light sensitivity the user changed while the
persisted settings were still loading: when that read completes it SHALL NOT restore a persisted value over the
user's newer choice, in the resolver and in the UI state alike. A field the user did not change SHALL still be
restored from disk.

#### Scenario: A change made while the read runs survives it

- **WHEN** the persisted settings carry Automatic and the sensor off, and the user sets the preference to On and
  the sensitivity to High after the start-up read has begun but before it completes
- **THEN** the completed read leaves the preference On and the sensitivity High, resolved and in the UI state,
  instead of restoring Automatic and off
- **Case**: `DarkModeLateRestoreTest.aChangeThatLandsBeforeTheReadKeepsBothFields`

#### Scenario: An unchanged field is still restored

- **WHEN** the persisted settings carry Off and Medium and the user changes neither field while the start-up read
  runs
- **THEN** the completed read restores Off and Medium into the resolver and the UI state
- **Case**: `DarkModeLateRestoreTest.untouchedFieldsAreStillRestoredFromDisk`

### Requirement: Which app-drawn elements stay visible in dark presentation

Dark presentation SHALL keep a clearly visible tone only for app-drawn elements that carry navigation-essential
information: the vehicle's own position marker and the active route. Every other app-drawn element SHALL dim to a
dark tone of its own hue family, a status-carrying overlay included. The exempt set SHALL stay small and SHALL be
enumerable from this specification, so a dark map shows few loud elements.

#### Scenario: The navigation-essential elements keep their dark tone

- **WHEN** dark presentation is active and the map draws the vehicle marker or the active route
- **THEN** the marker SHALL use its dark casing with its lighter dark-presentation core
- **AND** the route SHALL keep its own dark-presentation colours
- **AND** neither SHALL be dimmed by this requirement
- **Case**: `auto: AutoMapRendererMarkerDrawCacheTest` "aDarkPresentationChangeRebuildsThePalette"

#### Scenario: An overlay that carries no nav-essential information dims

- **WHEN** dark presentation is active and an app-drawn overlay that is neither the vehicle marker nor the route
  is drawn
- **THEN** it SHALL be drawn in a dark tone of its own hue family
- **AND** it SHALL NOT keep the tone it is drawn in under light presentation
- **Case**: `app: LocationMarkerOverlayPaletteTest` "theDrawnAccuracyRingUsesADarkerToneOfTheSameHueFamily",
  `auto: AutoMapRendererMarkerDrawCacheTest` "theAccuracyRingBranchesOnTheDarkPresentation"

#### Scenario: No overlay keeps a light literal while dark presentation is active

- **WHEN** every app-drawn overlay colour of this palette is resolved for dark presentation
- **THEN** each SHALL resolve to a different value than it does under light presentation
- **AND** none SHALL still be the presentation-independent literal it was before this palette existed
- **Case**: `core: GpsMarkerPaletteTest` "everyOverlayColourBranchesOnThePresentation"

### Requirement: The window before the first frame carries the presentation

The window the platform draws before the app's first Compose frame SHALL be painted from a window-background
colour resource that carries a night-qualified value, so a start in night mode never draws a light window behind
the resolve that fills it. On API 31 and later the splash screen's background SHALL name the same resource as the
window it hands over to, and the qualified theme SHALL repeat every item of the base start theme.

#### Scenario: A dark start window is dark

- **WHEN** the platform night mode is active and the window exists before the first Compose frame
- **THEN** the window background resolves the night-qualified `start_window_background`, whose relative luminance
  is below 0.2, while the default definition of the same colour is above 0.8
- **Case**: `StartWindowPresentationTest.aDarkStartWindowIsDark`

#### Scenario: The Android 12+ splash names the same background

- **WHEN** the app runs on API 31 or later
- **THEN** the v31 start theme repeats every item of the base start theme, and both `android:windowBackground`
  and `android:windowSplashScreenBackground` name `@color/start_window_background`
- **Case**: `StartWindowPresentationTest.theSplashWindowNamesTheSameBackground`
