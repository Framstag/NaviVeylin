# Tasks — the queue leads with the priority band

## 1. The band reader

- [x] 1.1 The pre-screen reads the band order from `tools/tooling.json`'s `bands.edges` through the profile reader, and
      names no band in an engine file.
- [x] 1.2 The item's band is read from its `prio/<band>` label; a label outside the declared set is reported and treated
      as no band.

## 2. The rank

- [x] 2.1 The rank's first key is the band; the ladder and the class order are the keys inside a band; the issue number
      is the last.
- [x] 2.2 An item with no band sorts after the scored items at its ladder position and its record carries `band: null`.
- [x] 2.3 The `agent/next-up` pin lifts above every band, unchanged.

## 3. The cases

- [x] 3.1 `prescreen#aLowerBandIsWorkedBeforeAHigherOne` — red on base in `evidence/red-on-HEAD.log` and
      `evidence/red-on-HEAD.xml`.
- [x] 3.2 `prescreen#theLadderBreaksATieInsideABand`.
- [x] 3.3 `prescreen#anUnscoredItemWaitsBehindTheScoredOnes`.
- [x] 3.4 `prescreen#thePinOutranksTheBand`.
- [x] 3.5 Revert-check: dropping the band key fails 3.1 — `evidence/mutation-band-key.log`.

## 4. Documents and evidence

- [x] 4.1 `guidelines/Backlog.md` §5 states the rank's three keys in order.
- [x] 4.2 `openspec validate the-queue-leads-with-the-priority-band --strict` passes.
- [x] 4.3 S.1 One pre-screen's order with the band column, in the archive's `evidence/` — `evidence/prescreen-order.txt`.
