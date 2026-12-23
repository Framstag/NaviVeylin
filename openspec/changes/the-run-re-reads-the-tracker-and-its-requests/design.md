# Design — the run re-reads the tracker and its requests

## The shape, in one paragraph

The item loop's boundary stops being "the next item of the list written at the start" and becomes "what the tracker and
the forge say *now*". Each boundary re-runs the pre-screen and re-reads the open requests, replaces the queue, lands or
sets aside what the requests answered, and starts whatever the reading makes startable — inside the same run, and never
inside an item that is already running.

## Decisions

### D1 — both readings, at every boundary

The queue and the requests are two halves of one question ("what can be worked now"), and a run that re-reads one and
not the other trades one stale answer for another. Measured cost of the pre-screen: **1m45s**, which is 1.5 % of the
65-minute floor an item is owed, so paying it per boundary is affordable; the request read is one `gh` call.

### D2 — the same run acts on what changed

A reading that only records is a reading the operator still has to act on by hand — which is the state this item exists
to end. An answered decision, a withdrawn hold, a filed item and a landed request all take effect at the boundary that
sees them.

### D3 — a boundary is between items, never inside one

An item's rules are the ones it started under: a gate that ran, a review round that read a diff, a cut that kept a patch
are not undone by a label changing underneath. The boundary acts on the *queue*, not on the item in flight, and a change
to a running item is read at its next start.

### D4 — the ceiling reads the requests as they are

`LOOP_MAX_IN_FLIGHT` counted a snapshot: four requests read once, four counted even when one was mergeable a second
later. The boundary re-reads them and, where the forge will land one, lands it — so the ceiling counts requests that are
genuinely in flight, not requests that were.

### D5 — the cost is recorded, and the reading is bounded by the run's own clocks

The pre-screen re-paid per boundary is a figure in `loop.conf` beside the item floor; a run whose remaining time cannot
pay one does not start a boundary (the floor rule already does that arithmetic, and the boundary is its first step).

### D6 — what this does not change

The lock stays one per repository and one per slot (the change `the-next-item-starts-while-the-gate-runs` owns the
slots); the rank order stays the pre-screen's; the decision cap stays a cap on what the *rule* left; the item's own
budget is untouched.

## Alternatives eliminated

- **Re-read only when the run would stop** (empty queue, ceiling reached). It catches the stopping case and misses the
  ordinary one: tonight's answered decisions sat untouched while the run had 683 minutes and 96 items in hand.
- **Act on the tracker only** (labels, new items) and leave the requests to the ceiling. That is half the model: the
  requests are what the ceiling is about.
- **Re-read inside an item.** It would let a label change re-decide work that has already been paid for.
- **A supervisor process beside the run.** The engine's own boundary is the one place that already knows what is in
  flight; a second process would need its own lock and its own view.

## Risks and their bounds

- **A tracker that flaps** (a label added and removed by another actor) is read again at each boundary and acted on once
  per boundary: an item whose eligibility changes twice in one item's lifetime is worked once, not twice.
- **A pre-screen that cannot answer** (an API outage) is not a stop: the boundary keeps the queue it has and records the
  reading it could not take, which is what #982's item is about.
- **Cost**: 1m45s per boundary is 13 % of an eight-item night; the figure is recorded so a project can see what the
  reading buys.

## Open decisions

none
