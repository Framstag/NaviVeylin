# The queue leads with the priority band

- LOOP-ROUTE: guidelines/Backlog.md §5

## Why

The metadata pass computes a band for every item — `prio/p0` … `prio/p3`, from severity × reach + confidence, written
as a label and as the `<!-- prio: band=… -->` marker — and **the loop reads none of it**: `grep -rn 'prio/' tools/loop/`
answers nothing, while the pre-screen's rank reads `class`, `category`, `pinned` and `issue`
(`tools/loop/prescreen.sh:832-866`).

So an item's band changes nothing about when it is worked. Measured 2026-12-17: the queue was led by
`build-and-harness` and `verification` whatever the bands said, and a `prio/p1` product bug stood behind `prio/p3`
harness items. The operator's own priority — the one quantity the metadata pass exists to compute — is decoration.

## What changes

1. **The band sorts first.** The rank orders items by their band (`p0` before `p1` before `p2` before `p3`), and the
   category ladder and class order break ties inside a band.
2. **The band order is read from the profile**, `tools/tooling.json`'s `bands.edges` — the same declaration the metadata
   pass writes from — so the engine names no band and a project that renames its bands needs no code change.
3. **An item with no band is last inside its ladder position**, and the record says so, so an unscored item is visibly
   waiting for the next metadata pass rather than silently jumping the queue.
4. **The pin still lifts above every band** (`prescreen.sh:861`), unchanged: a person's explicit `agent/next-up` outranks
   a computed band, and that is the escape hatch a wrong band needs.

## Impact

- `tools/loop/prescreen.sh` (the rank expression and the band reader), `tools/loop/loop.conf` (the band key's absence is
  named — the figures live in the profile), `guidelines/Backlog.md` §5 (the ranking's order).
- Cases: band before ladder, ladder inside a band, an unscored item last, and the pin above both.

## surface

surface: one pre-screen's order — `bash tools/loop/prescreen.sh --json | jq -r '.queue[] | "\(.rank) #\(.issue) \(.band // "none")"'`
