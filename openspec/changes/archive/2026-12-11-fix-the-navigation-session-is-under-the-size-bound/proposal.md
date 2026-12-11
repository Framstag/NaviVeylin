# Proposal — fix-the-navigation-session-is-under-the-size-bound

## Why

`auto/src/main/java/com/naviveylin/auto/navigation/NavigationSession.kt` is **1 005 lines**, past the `source-size`
row's bound of 1 000 — item #1305, class `improvement`, and the improvement is a non-defect: the row counts lines
per tracked file and files one item per path, and the item closes when that path drops under the bound
(`tools/sensors/sensors.json:79`, `"threshold": 1000, "comparison": "greater-than"`, over the shipped requirement
`openspec/specs/backlog-sensors/spec.md:508` — "A source file's size is a declared check").

**Root cause (one).** `NavigationSession.kt:82` declares the file's only class, and that class carries every topic
of the car navigation session — its state fields, the lifecycle overrides, the cold-start warmup, the deep-link
intake, the error notices, the screen stack and the companion — so the file's length is the sum of every topic that
lands there. The growth that crossed the bound is measured, not guessed: `00160cf6` ("the six sonar maintainability
rules are cleared") is the commit that last touched the file, and it is a `+163 −134` refactor of it — a net `+29`
lines, `976` before it and `1 005` after — so the path stands 39 lines above the 966-line baseline the item records.

**Red case — the number the delta must move, taken with the row's own measurement.** On base
`321c86f6c05751e9eb28e1983b17a5f87c57bb44`, project tree clean for that path, 2026-12-11
(`evidence/red-probe-head.log`):

```
$ ./tools/sensors/run.sh --only source-size
source-size: lines=1005 path=auto/src/main/java/com/naviveylin/auto/navigation/NavigationSession.kt
source-size: fingerprint=0c526ede… verdict=violation measurement=1005 issue=1305 action=annotated (still open)
```

The unit is re-derivable from the base commit without the run:
`git show 321c86f6:auto/src/main/java/com/naviveylin/auto/navigation/NavigationSession.kt | awk 'END{print NR}'`
→ `1005`.

**Green case — the same unit on this change** (`evidence/green-probe.log`, change root, 2026-12-11):

```
{"path":"auto/src/main/java/com/naviveylin/auto/navigation/NavigationSession.kt","measurement":"956","verdict":"clear",…,
 "claim":"… is 956 lines, inside the row's bound of 1000"}
```

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

surface: 0 cases added, 0 rewritten, 0 fixtures realigned — 5 call sites in the class call the three moved members
(`retryStartup` once, `showStartupFailure` three times, `showCarFailure` once) and every call site keeps its call
unchanged, because
`tools/look.sh 'showStartupFailure|retryStartup|showCarFailure' --path auto/src` finds the three definitions, five
call sites and one test comment that names `retryStartup`, and no case names the file a member lives in.

## What changes

The three members that push the car's error surface — `showStartupFailure`, `retryStartup` and `showCarFailure` —
leave the class and land in `NavigationSessionNotices.kt`, the file that already owns that topic: it holds
`NavigationSession.showError`, `NavigationSession.failureNoticeText` and `NavigationSession.scheduleSurfaceFailureReport`,
which are the three seams those members call. No requirement changes, no call site changes, no new file, no deleted
file, and the `source-size` measurement of this path drops from 1 005 to 956.

The two private members the moved bodies read — `navigationScreen` and `startWarmup` — become `internal`, which is
the visibility the file's own extension seams already use for every field a sibling file reads
(`NavigationSessionNotices.kt` reads `errorDismissalJob`, `calculationNotice`, `hostGate` and the rest the same way).
