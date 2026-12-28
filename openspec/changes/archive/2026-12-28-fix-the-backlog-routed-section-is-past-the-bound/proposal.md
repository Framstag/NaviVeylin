# Proposal — fix-the-backlog-routed-section-is-past-the-bound

## Why

`guidelines/Backlog.md` §5 "Who may write what" is **22 599 bytes in 224 lines**, past the routed-section bound
of **12 000 bytes** (~150 lines at 80 bytes/line). The row is `tools/sensors/metrics/doc-context.sh`'s
`routed-section-size` condition (fingerprint `c303f87b…`, item #1607, class `improvement`): the row counts a
routed section's bytes and files one item per (document, section), and the item closes when that section drops
under the bound. On base `08a2611` the condition reads `measurement=22599`, `verdict=violation`.

**Root cause (one).** §5 carries more than one question — who may write the tracker's labels and state, the
decision queue's rules, the questions a block and a skip ask, the queue's reader and the answer's shape, and the
shaping inbox — so one routed read is 22 599 bytes and the routing table has no smaller unit to name. The bound
is not in the document and is not this change's to move: `openspec/specs/documentation-ownership/spec.md`,
*The routing cost is measured* already states that a section a route names costs at most 12 000 bytes and that a
larger section is split into lettered sub-sections.

**Red case — the number the delta must move, taken with the row's own ruler.** `evidence/red-on-head.xml` /
`evidence/red-on-head.log`, run on base `08a2611` with a clean tree: `tests=4 failures=3` —

| case | message |
|---|---|
| `routed-read#bound` | `§5 is 22599 bytes, above the 12000-byte bound` |
| `routed-read#route` | `row(s) routing §5 miss sub-section(s): §5a §5b §5c §5d; 0 of 4 costs are stated` |
| `routed-read#numbers` | passes on HEAD — the counter-case: every section reference resolves |
| `routed-read#verbatim` | the four sub-sections do not carry their base blocks verbatim |

Green after the change: `evidence/green-after-fix.xml` / `evidence/green-after-fix.log`,
`tests=4 failures=0`, with `all 370 section references resolve`.

**Owning capability and requirement.** `documentation-ownership`, *The routing cost is measured* — it already
requires a routed section's cost to be measured, recorded and held under 12 000 bytes; this change conforms the
tree to it and adds no requirement, so the change declares `skip_specs: true`. The check that a reference still
resolves is the same capability's *A split section keeps its number and its citations* and stays untouched.

**Owning guideline section.** `AGENTS.md` "Documentation Map" (the routing table this change re-points) and
`guidelines/Backlog.md` §5, whose index names §5a, §5b, §5c and §5d.

- LOOP-ROUTE: guidelines/Backlog.md §5

## What Changes

- `guidelines/Backlog.md` — §5's four later blocks move **verbatim** into new lettered sub-sections:
  §5a "The decision queue's rules" (base lines 230–306), §5b "The questions a block and a skip ask" (base lines
  307–332), §5c "The queue's reader and the answer's shape" (base lines 334–380) and §5d "The shaping inbox"
  (base lines 382–407). §5 keeps its heading, its writer table and an index sentence naming §5a–§5d, and drops
  from 22 599 to 3 656 bytes. No sentence is rewritten.
- `AGENTS.md` — the row that routes `Backlog.md` §5 now also names §5a, §5b, §5c and §5d and states each
  measured cost: `§5a 8.4 kB, §5b 2.9 kB, §5c 5.4 kB, §5d 2.6 kB`.
- `tools/doc-routes.json` — the eleven rules the split moved are re-pointed to the sub-section that carries
  each, and §5a–§5d are added to the `guidelines/Backlog.*` route's reading set.

**Not breaking for a reader.** §5's heading remains, so every existing citation of §5 still resolves, and the
moved rules keep their names, so the rule-reference form still resolves them.

## Impact

Additive to the documentation map; no compiled path and no runtime behaviour change.

- Affected files: `guidelines/Backlog.md`, `AGENTS.md`, `tools/doc-routes.json`.
- Rollback: revert the three files. The split moves text rather than rewriting it, so a revert restores §5's
  original shape with no migration.
- Gate: no Gradle task is owed — the structural checks for `*.md`, `AGENTS.md` and `openspec/**`
  (`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `bash tools/gen-feature-list.sh
  --check-classification`) stand in (`tools/loop/loop.conf`, `LOOP_GATE_SUITES`).

## Related, not in this change

The general bound over every routed section and the per-(document, section) sensor that enforces it are issue
`#197`'s; this change splits only the one section the item names.
