# Design

See `proposal.md` — Why for the driver's symptom and the three facts that make it possible, and
`specs/auto-search/spec.md` for the three scenarios this design has to satisfy.

## Context

The car search template is rebuilt on every published state of the search gate
(`SearchScreen.kt:139-165`): `Idle` (nothing), `Searching` (`invalidate`), `Cleared` (empty query,
suggestions), `Completed` (rows + the query that produced them). For a two-character query the screen
serves three templates — one after the first character (`Cleared`), one when the debounced search
starts (`Searching`), one when it completes — and the host owns the field's text throughout.

Three current facts bound the design:

- The field's text is host-only for a search opened from the root: `setInitialSearchText` runs only
  for a pushed history screen (`SearchScreen.kt:177-179`, `RootScreen.kt:140`).
- While a search is in flight, `lastQuery` holds the *previous* completed query (`""` on the first
  search of the session) and `SearchGateState.Searching` carries no query at all
  (`SearchGate.kt:23`).
- The `Searching` branch serves `setLoading(true)` and no item list (`SearchScreen.kt:184-185`).

Constraints that are not this change's to move: nothing native on the host thread
(`guidelines/Design.md` §4 — the template build already resolves icons from a cache for that
reason); one publication is one template refresh; the fault guard `carSearchTemplate` stays the only
route out of `onGetTemplate`.

## Goals / Non-Goals

**Goals**

- Every template this screen serves carries the text the driver typed and at least one row.
- The two new cases fail on HEAD for a reason in the code, not in a host, and stay green afterwards.
- No change to the shared search gate or to the three phone surfaces that read it.

**Non-Goals**

- Explaining or working around any specific host's input-session behaviour. The change removes the
  two template properties a host could reset the field on; it does not model a host.
- The search's result content, ranking, debounce, minimum length or request lifecycle — all owned
  by `auto-search`, `search-result-lifecycle` and `search-result-ranking` and unchanged.

## Decisions

### D1 — The typed text is carried by the screen, not by the shared gate state

Remember the last text the host reported at the one place that sees it
(`SearchCallbackImpl.onSearchTextChanged`, `SearchScreen.kt:370`) and use it in `buildTemplate` as
the template's search text unconditionally — not only for a pushed history screen.

*Alternatives*

- `SearchGateState.Searching(query)`: the honest owner, and it removes the stale-`lastQuery` window
  by construction. Rejected on cost: the state is a shared sealed type read by four surfaces
  (`SearchScreen.kt:149`, `RoutePanelViewModel.kt:257`, `MapCanvasViewModelSearch.kt:944`,
  `MapCanvasViewModelPoi.kt:117`), and none of the three phone readers needs the in-flight query —
  they publish their own text from Compose. Widening a shared type for one reader is the expensive
  way to fix one screen. If a second surface ever needs it, this becomes the right move and the
  screen field goes away.
- Reading `lastQuery` and clearing it on `Searching`: keeps the source in the state machine but
  leaves the first search of a session with `""`, which is exactly the case the driver hits.

*Consequence to accept:* the screen holds a second copy of the text next to `lastQuery`. They differ
only while a search is in flight, and the case that asserts the in-flight carry pins the difference.

### D2 — A refresh during a search keeps the previous list instead of a bare loading template

Serve the list that was already on screen (suggestions on the session's first search, the previous
results afterwards) and **drop `setLoading(true)`**. The 2026-12-14 capture decided this: the head
unit's keyboard display is destroyed 52 ms after the template that carries the loading flag and no
rows (see "Measured on the car" below), so a loading template without a list is what ends the
driver's input session. A list without the flag keeps the screen's content stable across the
refresh.

*Alternatives*

- A "searching…" row: satisfies the invariant, but on the session's first search it replaces the
  suggestion rows the driver is looking at, and it is a new string both variants would have to
  translate for a car-only state.
- Keep serving `setLoading(true)` alone and fix only the text (D1): the cheapest possible change, and
  it leaves the loading template's effect untested — the case would assert a row and be red.

### D3 — Not taken: `rowTitle`'s empty fallback

`rowTitle` (`core/.../ResultRowText.kt:37-44`) can return `""` and `Row.Builder().setTitle("")`
throws, landing the build in `errorSearchTemplate` (`SafeScreen.kt:103-118`) with a no-op callback —
M3 of the proposal. The 2026-12-14 capture holds no `TEMPLATE` "template build failed" line, so M3 is
not what the driver met and this change does not touch it. It stays a cheap hardening worth its own
item the day a row build is reported failing, and it needs its own case (the empty-label entry).

## Risks / Trade-offs

- **M4 (a native fault on the first car search) is excluded, not disproved for every car** → the
  2026-12-14 capture holds no crash, native crash, ANR or tombstone for the app, so the change is
  written to the mechanism the log shows (M1/M2) and excludes M3; a M4-class fault on another head
  unit would make this change correct but insufficient, and it is the item's own verification (task
  5.1) that would say so.
- **`setLoading` may be the trigger, not the missing rows** → D2 keeps the shape as a measured
  choice; the case asserts the invariant (a row), so both shapes stay valid and the car check
  decides.
- **A carried search text can fight a host that manages the field itself** → the text carried is the
  text the host last reported, so a host that owns the field sees no change; a host that restores
  from the template gets what the driver typed. The alternative (never setting it) is today's
  behaviour and is what the report describes as a reset.
- **Second copy of the text can drift from the gate's** → only while a search is in flight, and one
  case pins it.

## Migration Plan

Single screen file plus its test; no persisted state, no host contract, no resource change. Rollback
is `git revert` of that file pair — the requirement's scenarios are additions to an existing
behaviour, so the shipped spec stays coherent either way.

## Open decisions

none

_Both questions this design carried were answered by the 2026-12-14 car capture — see "Measured on the
car" above for the sequence and for D2's shape._

## Measured on the car (2026-12-14, Pixel 8, AA projection, local head unit)

One reproduction, `adb logcat` ring buffer on the phone (the phone runs the app under projection):

```
15:20:35.248  host <- SearchTemplate #1     search screen opened (suggestions)
15:20:36.225  host <- SearchTemplate #2     the Searching rebuild: loading=true, NO item list
15:20:36.277  Release VirtualDisplay TouchInputMethod      52 ms later, never re-created
15:20:36.4x   Gboard cold-starts (nativeloader, Delight5.loadLibrary)
15:20:36.448  search: slot=car gen=4 aborted=false nativeMs=225
15:20:36.518  SearchScreen  Search results: 20 for 'me'
15:20:36.556  host <- SearchTemplate #3     results
15:20:38.553  MapScreen  Map surface available             the driver leaves the search to retry
15:20:38.609  host <- MapWithContentTemplate             the map is on top again
15:20:38.976  CAR.IME  Client requested to stop input without starting input first
```

The owner's own observation of that moment, which the log cannot show: **the keyboard vanished, the
search screen stayed.** So the reset is the input session alone — the results were never lost and the
screen never dismissed itself. The last two lines are the driver backing out to retry, and the
library's stop-input request then arriving against the session the host had already ended at
36.277 — the same desync seen from the other side, not a second defect.

What this settles:

- **M4 is out.** DropBox holds no `data_app_crash`, `data_app_native_crash`, `data_app_anr` or
  `SYSTEM_TOMBSTONE` entry for the app. Nothing died.
- **M3 is not present.** No `TEMPLATE` "template build failed" line in the window the buffer held.
  (The error fallback is also a `SearchTemplate`, so the received types alone cannot exclude it; the
  absent line does.)
- **M1/M2 is the mechanism, and D2's shape is decided:** the head unit's keyboard virtual display is
  destroyed 52 ms after the template that carries `setLoading(true)` and no list, the IME process
  cold-starts behind it, and the host later reports the input lifecycle out of step ("Client
  requested to stop input without starting input first"). The driver's input session ends inside the
  loading window, before the results are ever served.
- **Consequence for D2:** the in-flight template drops `setLoading(true)` and keeps a list. A loading
  flag on a template with no rows is what the host answered by tearing the input down; rows without
  the flag keep the screen's content stable across the refresh.

Unproven and left to the fix's own evidence (tasks 5.1): whether the input display returning is
sufficient, i.e. that the same query now survives a pause between keystrokes. The mechanism above is
an ordering of host events, not a causal proof that only `setLoading` produces it — the car check
repeats the same capture and compares it against this one.
