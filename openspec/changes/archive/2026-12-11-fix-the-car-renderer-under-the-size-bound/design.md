# Design — fix-the-car-renderer-under-the-size-bound

## Root cause (one)

`AutoMapRenderer.kt:57` declares the file's only class, and that class carries every topic of the car-surface
renderer — its state fields, the surface lifecycle, the overlay and viewport setters, the follow commands, the
loop control and the companion — so the file's 1 107 lines are the sum of every topic that ever landed there.
Nothing else in the tree adds a line to it: the bound is per file (`tools/sensors/metrics/source-size.sh`
counts `git ls-files -z '*.kt' '*.java'`), so a file that carries every topic is over it exactly when the
topics collectively are.

## The single fix

Move three topic groups out of the class as **extension functions** on `AutoMapRenderer` in the same package,
into the topic file that already exists for each, and keep the two surface callbacks as thin delegating
members whose bodies move with the render pipeline.

| destination | what it takes | lines out | lines in |
|---|---|---|---|
| `AutoMapRendererFollow.kt` | `reCenter`, `reengageFollow`, `isFollowMode` | 82 | 86 |
| `AutoMapRendererRender.kt` | the bodies of `onSurfaceCreated` / `onSurfaceDestroyed`, as `applySurfaceCreated` / `applySurfaceDestroyed` | 42 | 46 |
| `AutoMapRendererLoops.kt` | `publishFrameWaitExhausted` | 12 | 15 |
| `AutoMapRenderer.kt` | the class, 1 107 → **983** lines (136 out, 12 stub lines in) | — | — |

Every moved body is byte-identical to its original; only its receiver moves from an implicit `this` to an
explicit `AutoMapRenderer`. Kotlin resolves a same-package extension without an import, so 25 of the 27 files
that call these members are untouched; only the two test sources in other packages (`FreeDrivingScreenTest.kt`)
needs the import. Revert is a single `git revert`, and no statement changes with it.

**Why these members, and not the ones the car renderer's cases intercept.** The cases hold a `spyk` of this
class and verify the calls that cross the gate. The set was found by measurement, not by reading: an earlier
attempt that also moved `setGpsMarker`..`destinationMarkerState`, `markerViewport`, `committedViewportCenter`
and `activeBackgroundJobCount` left five cases red — `RendererGateTest`, both of `CarMapViewportTest`'s
publish cases, `DetailsScreenTest` and `RendererTestRuleTest` — because a stubbed member stops answering once
it is a static extension; a further attempt that moved the pane/inset setters failed
`RendererGateTest > aSecondPublishReplaysTheStateSlotsAndNotTheOneShotIntents` at
`verify(exactly = 1) { second.setHostTopInset(34) }`. What remains movable is exactly the set no case
intercepts, and the suite that proves it is `evidence/`'s focused XMLs: `RendererGateTest`
`tests="22" skipped="0" failures="0"`.

**Why the surface callbacks keep a member.** `RendererGateTest > bufferedSlotsReplayOnPublishInDefinedOrder`
verifies the callback's own ordered record (`AutoMapRenderer(#48).setSurface$auto(…)` follows it), so the
recorded call must stay a member: the member keeps its name and signature and delegates, the work moves. An
extension in place of the member failed that case with "calls are not in verification order".

**Why no new file.** `com.naviveylin.auto.render` is at its row's extent ceiling: a version of this change
that added two files in that package left `StructureReportTest > greenRunPrintsFigures` red, the check
reporting `rows=57 files=922 exemptions=19 rules=12 extent=43` against a tree it does not pass, and
`Structure.md` §3's rule is that a row over the ceiling is split, not granted. The members land in the topic
files that already exist, so the declaration's file count stays at 920 and no `architecture/structure.tsv` row
is added.

**Blast radius.** Four production files, one test-source import, no call site, no requirement, no new file,
no declaration row: 6 files, +152 / −128 (`git diff --stat`).

**Alternatives the evidence eliminated.**

- *A collaborator extraction* — the shape the merged change #1283's message says this file "owes", on the
  premise that "every public method it carries is verified on a mockk spy". The premise does not hold for the
  six members this change moves: the focused XMLs in `evidence/` are green with them moved. Extraction would
  change every read of the state fields across six topic files for no behavioural gain, and the item's claim
  is the path's length, which the move settles.
- *Moving the spied setters and adjusting the cases* — refuted above by the red cases; adjusting them would
  delete the verification the gate's replay guarantee rests on.
- *Adding extension files in the package* — refuted by the row-extent check above.
- *Raising the bound* — not this item's to move: the bound is the row's (`sensors.json:79`) and the item
  closes on the path dropping under it, not on the bound rising.
