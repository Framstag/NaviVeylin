# Design — fix-the-backlog-routed-section-is-past-the-bound

## Root cause

The routing table routes to a **section**, and a guideline's lettered `## ` headings are its routing unit.
`guidelines/Backlog.md` §5 carried more than one question — the writer table, the decision queue's rules, the
questions a block and a skip ask, the queue's reader and the answer's shape, and the shaping inbox — so the one
routed read is 22 599 bytes, past the 12 000-byte bound, and the table has no smaller unit to name. There is no
second mechanism: the section grew rule by rule, each added in place.

## The ruler

Every number here, in `AGENTS.md`'s row and in `evidence/red-probe.sh`, comes from one ruler: **a section's
cost is the byte count of its lines from the `## ` heading through the line before the next `## ` heading**, which
is the ruler `documentation-ownership`, *The routing cost is measured* states. The document is ASCII, so bytes
and characters agree. The whole table is one command, `./tools/check-doc-routes.sh --sizes`, and it prints every
section with its number; the `kB` figures in `AGENTS.md` are bytes/1000 at one decimal.

| section | before | after |
|---|---|---|
| §5 Who may write what | 22 599 B / 224 lines | 3 656 B / 48 lines |
| §5a The decision queue's rules | — | 8 425 B / 80 lines |
| §5b The questions a block and a skip ask | — | 2 881 B / 29 lines |
| §5c The queue's reader and the answer's shape | — | 5 371 B / 50 lines |
| §5d The shaping inbox | — | 2 645 B / 29 lines |

## The single fix

Move §5's four later blocks into new lettered sub-sections, placed in document order: base lines 230–306 into
**§5a**, 307–332 into **§5b**, 334–380 into **§5c** and 382–407 into **§5d**; add an index sentence under §5's
unchanged heading; and re-point the `AGENTS.md` row and the `tools/doc-routes.json` rules at the sub-section
that carries each. This is one mechanical edit: every moved block is **byte-identical to its base lines** (the
`routed-read#verbatim` case), so no sentence is rewritten, and §5 keeps its heading, its writer table and its
rank paragraph.

**Why the next free letters under §5 and not a suffix of §5a.** The routing grammar resolves a section number as
`<digits><one optional letter>` (`tools/check-doc-routes.sh`, and the same shape in `tools/check-rule-routes.sh`),
so a second letter — `§5ai` — is not a section number the checks can resolve. §5 had no lettered sub-sections,
and the split takes the next free letters §5a–§5d under the same parent, keeping the document's letters in order
and the parent §5 as the index.

**No check changes.** `tools/check-doc-routes.sh` already accepts a letter-suffixed number and reads a bare `§N`
as the parent; its invariant that a routing row's stated `kB` equals the section it names is satisfied by
retuning the row. `tools/check-rule-routes.sh` matches a rule by document and name, which the move keeps, so its
reading set is unchanged — only the map's section prefixes for the eleven moved rules are corrected. The
`routed-read#numbers` counter-case runs the full route check and reports `all 370 section references resolve`.

**The route check is the gate for these paths** (`tools/loop/loop.conf`, `LOOP_GATE_SUITES`: `*.md`, `AGENTS.md`
and `openspec/**`). No compiled path is touched, so no Gradle task is owed.

## Blast radius and rollback

- `guidelines/Backlog.md`: the split, index sentence and headings only.
- `AGENTS.md`: one routing row gains four priced sub-section references.
- `tools/doc-routes.json`: eleven rule references and one section list re-pointed.
- Rollback: revert those three files; the moved text is verbatim, so §5 returns to its original bytes.

## Alternatives the evidence eliminated

- **Move the later detail into a companion document** (`guidelines/Backlog.why.md`, keeping `§N` stubs).
  Eliminated: the moved text is normative — its rules are referenced by rule name from `tools/doc-routes.json`
  and other documents — and a companion is not a routing unit, so it would take the rules out of the set a
  session is routed to read.
- **Leave §5 and only state its cost in the row.** Eliminated by the item: the row already states 22.6 kB and
  the sensor still files the violation, so it buys no relief and the section stays past the bound.
- **Split §5 into `§5a`/`§5ai`.** Eliminated by the grammar above: a two-letter suffix is not a section number
  the route checks resolve, so the new sub-section would be unroutable.
