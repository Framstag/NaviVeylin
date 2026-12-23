# Design — fix-roundabout-exit-ordinal-records-unbounded

## Root cause

`NavigationTemplateMapper.carriesExitNumber` (`:120` after this change) tests
`turnTypeFor(step) == TurnType.ROUNDABOUT_LEAVE && step.exitOrdinal > 0` and documents no upper bound,
while the number-bearing maneuver types it selects have no documented maximum
(`Maneuver.Builder.setRoundaboutExitNumber` documents `@IntRange(from = 1)` only). Nothing beside the
guard says whether the absent upper bound is deliberate; a reader must re-derive the DHU refusal, the
glyph measurement and the size-dependent legibility figure to know. The mechanism is the missing record,
not a defect in the guard — no requirement contradicts either choice, and the owner's recorded decision
of 2026-12-21T15:50:35Z settles option (a).

## The single fix

Extend the KDoc of `carriesExitNumber` to state the decision and its reason:

- **No upper bound** on `step.exitOrdinal`; the bottom bound (`> 0`) stays, because
  `setRoundaboutExitNumber` requires a positive value and the host builder rejects a number-bearing type
  with no number.
- The host API documents `@IntRange(from = 1)` and no maximum.
- The app's numbered glyph shrinks any number to fit the ring and never clips it — measured ordinal 112
  → 48×24 px inside a 57 px inner diameter (`app(device): RoundaboutExitGlyphDeviceTest`).
- The host's own rendering is unobservable here: `desktop-head-unit` is refused by this shell's allowlist
  and is the AOSP reference renderer rather than Google's projection host (design D6 of the archived
  `fix-roundabout-exit-number`).
- A two-digit clamp is rejected: ordinal 112 measures 0.250 of the symbol's edge at 48 px but 0.143 at
  the phone overlay's 168 px, below the 0.16 floor ordinals 1/3/12 hold to, so the threshold is
  size-dependent rather than measured.

The same KDoc's earlier sentence ("the app supplies no icon for it") is corrected to say the number is
supplied both to the host and as the app's own glyph, which is what `stepForStep` does.

## Blast radius

One production file, one KDoc block, no executable line changed: no signature, no branch, no resource,
no test. `./tools/look.sh 'carriesExitNumber'` reports 5 matches in 4 files; the only production site is
`NavigationTemplateMapper.kt:120` and its one call at `:157`. The other matches are archived evidence and
the earlier change's tasks. The only compiled effect is recompilation of the file.

## Rollback

Revert the KDoc hunk: the guard returns to the undocumented comment and the red probe reads no recorded
bound again. Nothing else depends on the comment.

## Alternatives the evidence eliminated

- **Clamp the ordinal at two digits (option b).** Eliminated by the only legibility measurement: ordinal
  112 measures 0.250 at 48 px but 0.143 at the phone overlay's 168 px, below the 0.16 floor ordinals
  1/3/12 hold to. There is no size-independent threshold, so a clamp would be a judgement on no
  measurement; the recorded decision chooses option (a).
- **Leave the guard uncommented and rely on the tracker item.** Eliminated by the red probe: the file
  carries zero matches for `upper bound|unbounded|clamp` (`evidence/red-probe-head.log`), so the next
  reader would re-derive the same absence and re-file it — the item exists to stop exactly that.
- **Observe the host's own upper bound on the Desktop Head Unit.** Eliminated by the shell allowlist
  (`desktop-head-unit` is a permanent refusal in this project's loop children) and by D6: the DHU is the
  AOSP reference renderer rather than Google's projection host, so its answer would not be evidence about
  the host drivers use.
- **Change the guard's behaviour to clamp at some other threshold.** No requirement states a maximum
  (the renderer spec holds legibility at the smallest surface, which the glyph satisfies for any
  ordinal), and the owner's recorded decision settles the choice; a behaviour change would be work nobody
  authorised.

## Verification

The change is a comment: no JUnit case is added or rewritten. The structural red/green probe of the file
(`tools/look.sh 'upper bound|unbounded|clamp'`) is the red case, and a revert-check puts the base comment
back so the probe reads zero matches before restoring the fixed file byte for byte. The compiled-file
gate (`./tools/loop/gate.sh`) still runs the project's unit suite over the touched Kotlin file.

## Threading model and lifecycle

None: the change alters a comment only, adds no thread, dispatcher, coroutine, cache or lifecycle state.
