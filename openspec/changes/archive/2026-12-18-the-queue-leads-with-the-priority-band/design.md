# Design — the queue leads with the priority band

## The shape, in one paragraph

The rank's first key is the band the profile declares; the category ladder and the class order are the keys inside a
band; the issue number is the last. A pin lifts an item above all of it, and an item nobody has scored sorts last inside
its own ladder position.

## Decisions

### D1 — band first, ladder breaks ties

The band is the one quantity computed from severity, reach and confidence; the ladder is a standing preference about
*where* work matters. When they disagree the computed priority wins, because a `p1` bug is the thing the operator has
said matters most, and the ladder is what to do when nothing is urgent. The ladder keeps its full power inside a band,
which is where tonight's queue spent most of its time (nearly every eligible item is `p3`).

### D2 — the band order is the profile's

`tools/tooling.json`'s `bands.edges` declares `p0` … `p3` with their ranges, and the metadata pass writes from the same
section. The pre-screen reads the order from there and names no band, so renaming or adding a band is a profile edit,
and the portability check keeps the engine free of the spelling.

### D3 — an unscored item is last, and says so

An item filed since the last metadata pass carries no band. It sorts after the scored items at its ladder position, and
the record carries `band: null`, so the next metadata pass is visibly owed rather than the item silently leading.

### D4 — the pin outranks the band

`agent/next-up` lifts an item above every band, unchanged (`prescreen.sh:861`). A computed band can be wrong — the score
is a model's — and the escape hatch must be stronger than the thing it corrects.

### D5 — what this does not change

The exclusion verdicts, the decision cap, the in-flight ceiling, the worked-class deprioritisation and the queue's
re-screening are untouched: this changes the order of the *workable* items and nothing about which items are workable.

## Alternatives eliminated

- **Ladder first, band inside it.** It leaves the operator's own priority unable to move an item between categories,
  which is the state the item measured.
- **Only a high band jumps the queue.** A recorded threshold is a second tuning knob for a question the bands already
  answer, and it leaves `p2` behind `p3` build items.
- **Pin only, no ranking change.** It works, and it needs a person per item — the manual act this change removes for the
  computed case.

## Risks and their bounds

- **A wrong band leads the queue.** The score is a model's; the pin (D4) is the override, and the metadata pass records
  its basis on the item so a wrong band is arguable.
- **A band that goes stale** (an item's severity changing) is the metadata pass's TTL (`bands.ttlDays`), not this
  change's.
- **A project with no bands** falls back to the ladder exactly as today: no band section, no first key.

## Open decisions

none
