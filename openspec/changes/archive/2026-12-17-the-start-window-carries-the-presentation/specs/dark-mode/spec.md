## ADDED Requirements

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
