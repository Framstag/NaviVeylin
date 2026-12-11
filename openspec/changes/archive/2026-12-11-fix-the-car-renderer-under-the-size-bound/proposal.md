# Proposal — fix-the-car-renderer-under-the-size-bound

## Why

`auto/src/main/java/com/naviveylin/auto/render/AutoMapRenderer.kt` is **1 107 lines**, past the `source-size`
row's bound of 1 000 — item #1301, class `improvement`, and the improvement is a non-defect: the row counts
lines per tracked file and files one item per path, and the item closes when that path drops under the bound
(`tools/sensors/sensors.json:79`, `"threshold": 1000, "comparison": "greater-than"`, over the shipped
requirement `openspec/specs/backlog-sensors/spec.md:508` — "A source file's size is a declared check").

**Root cause (one).** `AutoMapRenderer.kt:57` declares the file's only class, and that class carries every
topic of the car-surface renderer — its state fields, the surface lifecycle, the overlay and viewport setters,
the follow commands, the loop control and the companion — so the file's length is the sum of every topic that
lands there, and each topic that grows grows that sum.

**Red case — the number the delta must move, taken with the row's own measurement**
(`evidence/red-probe-head.log`):

```
$ SENSORS_THRESHOLD=1000 SENSORS_CONDITIONS='[]' bash tools/sensors/metrics/source-size.sh
{"path":"auto/src/main/java/com/naviveylin/auto/render/AutoMapRenderer.kt","fingerprint":"d85c2f0d…","measurement":"1107","verdict":"violation","baseline":"","title":"auto/src/main/java/com/naviveylin/auto/render/AutoMapRenderer.kt: 1107 lines","claim":"auto/src/main/java/com/naviveylin/auto/render/AutoMapRenderer.kt is 1107 lines, past the row's bound of 1000"}
```

On base `2961fee39d8c041646428381d819777c105b5d44`, project tree clean for that path, 2026-12-11T06:44Z.

**Green case — the same probe on this change** (`evidence/green-probe.log`, change root,
2026-12-11T06:54Z): `"measurement":"983","verdict":"clear"`.

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

surface: 0 cases added, 0 rewritten, 0 fixtures realigned — 27 files of the module call the six moved members
(177 call sites) and every call site keeps its call unchanged:
`tools/look.sh '\.(reCenter|reengageFollow|isFollowMode|onSurfaceCreated|onSurfaceDestroyed|publishFrameWaitExhausted)\(' --path auto/src --files`.

## What changes

Three topic groups leave the class and land in the file that already owns that topic, as extension functions
on `AutoMapRenderer` in the same package. No requirement changes, no call site changes, no new file, and the
`source-size` measurement of this path drops from 1 107 to 983.
