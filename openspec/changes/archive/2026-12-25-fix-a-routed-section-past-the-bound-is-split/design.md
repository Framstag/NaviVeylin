# Design — fix-a-routed-section-past-the-bound-is-split

## Root cause

The routing table routes to a **section**, and a guideline's lettered `## ` headings are its routing unit.
`guidelines/DesignCrossVariant.md` §8a accumulated two questions — the car host path and surface, and the fault
isolation every host-mutating scope carries — so the one routed read is 12 305 bytes, past the 12 000-byte
bound, and the table has no smaller unit to name. There is no second mechanism: the section grew rule by rule,
each added in place.

## The ruler

Every number here, in `AGENTS.md`'s rows and in `evidence/red-probe.sh` comes from one ruler: **a section's cost
is the byte count of its lines from the `## ` heading through the line before the next `## ` heading**, which is
the ruler `documentation-ownership`, *The routing cost is measured* states. The document is ASCII, so bytes and
characters agree. The whole table is one command, `./tools/check-doc-routes.sh --sizes`, and it prints every
section with its number; the `kB` figures in `AGENTS.md` are bytes/1000 at one decimal.

| section | before | after |
|---|---|---|
| §8a The car host path and the surface | 12 305 B / 146 lines | 6 815 B / 84 lines |
| §8b The screen-observation seam, cross-variant parity and distribution | 3 038 B / 34 lines | 3 038 B / 34 lines |
| §8c The fault isolation of host-mutating work | — | 5 540 B / 64 lines |

## The single fix

Move §8a's second question into a new lettered sub-section, **§8c**, placed after §8b, and re-point the two
`AGENTS.md` rows at it. This is one mechanical edit: the moved block is **byte-identical to base lines 151–212**
(the `routed-read#verbatim` case), so no sentence is rewritten, and §8a keeps its heading and its remaining text.

**Why the next free letter under §8 and not a suffix of §8a.** The routing grammar resolves a section number as
`<digits><one optional letter>` (`tools/check-doc-routes.sh`, and the same shape in `tools/check-rule-routes.sh`),
so a second letter — `§8ai` — is not a section number the checks can resolve. §8 already letters its
sub-sections, §8a and §8b, and the number the routing table names is one of them; the split takes the next free
letter under the same parent, keeping the document's letters in order and the parent §8 as the index.

**No check changes.** `tools/check-doc-routes.sh` already accepts a letter-suffixed number and reads a bare `§N`
as the parent; its invariant that a routing row's stated `kB` equals the section it names is satisfied by
retuning the two rows. `tools/check-rule-routes.sh` matches a rule by document and name, which the move keeps, so
its reading set is unchanged — only the map's section prefix for the five moved rules is corrected. The
`routed-read#numbers` counter-case runs the full route check and reports `all 367 section references resolve`.

**The route check is the gate for these paths** (`tools/loop/loop.conf`, `LOOP_GATE_SUITES`: `*.md`, `AGENTS.md`
and `openspec/**`). No compiled path is touched, so no Gradle task is owed.

## Alternatives the evidence eliminated

- **Move the fault-isolation detail into a companion document** (`guidelines/DesignCrossVariant.why.md`, keeping
  `§N` stubs). Eliminated: the moved text is normative — its rules are referenced by rule name from other
  documents and from `AGENTS.md` — and a companion is not a routing unit, so it would take the rules out of the
  set a session is routed to read.
- **Leave §8a and only state its cost in the row.** Eliminated by the item: the row already states 12.3 kB and
  the sensor still files the violation, so it buys no relief and the section stays past the bound.
- **Split §8a into `§8a`/`§8ai`.** Eliminated by the grammar above: a two-letter suffix is not a section number
  the route checks resolve, so the new sub-section would be unroutable.
