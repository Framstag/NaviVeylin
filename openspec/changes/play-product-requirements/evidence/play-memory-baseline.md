# Play memory and DEX baseline

Recorded: 2026-12-23. Requirement source: Google Play Console Help, "Memory Usage Optimization"
(https://support.google.com/googleplay/android-developer/answer/18852573?hl=en), effective
2027-02-15. The page defines two Android vitals P90 metrics measured daily over a rolling 7-day
period: **Memory usage (Anonymous RSS + Swap)** and **Bitmap memory usage**, for mobile and tablet
devices; and a **DEX Code Optimization** requirement for bundles above the DEX threshold.

## Documented thresholds (source: the Play Console Help page above)

Memory usage (Anonymous RSS + Swap), apps — 90th percentile:

| Physical RAM (total memory) | Foreground | User-perceived services | Background |
|---|---|---|---|
| 0–4 GB (0–3200 MB) | N/A | N/A | N/A |
| 4 GB (3200–4800 MB) | 2 GB | 1 GB | 1 GB |
| 6 GB (4800–6800 MB) | 2.25 GB | 1.25 GB | 1.25 GB |
| 8 GB (6800–9216 MB) | 2.25 GB | 1.5 GB | 1.5 GB |
| 12 GB (9216–14336 MB) | 3.25 GB | 1.75 GB | 1.75 GB |
| 16 GB (14336–18432 MB) | 4.25 GB | 2 GB | 2 GB |
| 16 GB + (above 18432 MB) | N/A | N/A | N/A |

Bitmap memory usage follows the same daily P90 measurement. The page states bitmaps are not rendered
unless the UI is visible and apps must release them in non-foreground states; the compliance
threshold in the background state is slightly above zero so the app can respond to `TrimMemory`
signals during transitions. The exact bitmap table is on the same page.

DEX Code Optimization: apps whose DEX exceeds the threshold (10,000,000 bytes packaged `*.dex`) must
reach at least 25 % coverage across the applicable optimization, shrinking and obfuscation metrics.

## Play Console Android vitals P90 baseline (phone + tablet)

Not captured in this unattended run: the Play Console account/reporting API is not available in the
worktree. The owner must record the daily P90 **Anonymous RSS + Swap** and **Bitmap memory usage**
for the phone and tablet form factors from Play Console -> Android vitals -> Memory (or the Google
Play Developer Reporting API), with the measured date and the applicable threshold from the table
above. If any recorded metric is at or above its threshold, file an issue naming the metric, value
and threshold.

## On-device `dumpsys meminfo` baseline

Not captured in this unattended run: `adb devices` listed no attached device/emulator. Recipe
(freshly started process per sample, per `guidelines/BuildNative.recipes.md` §10c):

```bash
./gradlew :app:assembleMobileDebug
adb install -r -t app/build/outputs/apk/mobile/debug/*.apk
# open the map, render a frame, record the UI state (map canvas visible, car session inactive)
adb shell dumpsys meminfo com.framstag.naviveylin
```

Record the date, UI state, and the `TOTAL PSS`, `Graphics`, `GL mtrack`, native heap and
`Bitmap (malloced)` figures; repeat for the car-session/background state used by the release.
