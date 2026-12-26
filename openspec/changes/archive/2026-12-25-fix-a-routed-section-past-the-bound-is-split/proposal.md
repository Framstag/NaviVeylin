# Proposal — fix-a-routed-section-past-the-bound-is-split

## Why

`guidelines/DesignCrossVariant.md` §8a is **12 305 bytes in 146 lines**, past the routed-section bound of
**12 000 bytes** (~150 lines at 80 bytes/line). The row is `tools/sensors/metrics/doc-context.sh`'s
`routed-section-size` condition (fingerprint `2eb4d10b…`, item #1608, class `improvement`): the row counts a
routed section's bytes and files one item per (document, section), and the item closes when that section drops
under the bound. On base `0d3fbdf` the condition reads `measurement=12305`, `verdict=violation`.

**Root cause (one).** §8a carries two questions — *the car host path and the surface* (the manoeuvre, label and
host-mutation rules) and *the fault isolation every host-mutating scope carries* (the fault-handler, loop,
bookkeeping and trip-update rules) — so one routed read is 12 305 bytes and the routing table has no smaller unit
to name. The bound is not in the document and is not this change's to move:
`openspec/specs/documentation-ownership/spec.md`, *The routing cost is measured* already states that a section a
route names costs at most 12 000 bytes and that a larger section is split into lettered sub-sections.

**Red case — the number the delta must move, taken with the row's own ruler.** `evidence/red-on-head.xml` /
`evidence/red-on-head.log`, run on base `0d3fbdf` with a clean tree: `tests=4 failures=3` —

| case | message |
|---|---|
| `routed-read#bound` | `§8a is 12305 bytes, above the 12000-byte bound` |
| `routed-read#route` | `2 row(s) route §8a without naming §8c; 0 row(s) state §8c's cost` |
| `routed-read#numbers` | passes on HEAD — the counter-case: `all 367 section references resolve` |
| `routed-read#verbatim` | `§8c does not carry the base commit's lines 151-212 verbatim` |

Green after the change: `evidence/green-after-fix.xml` / `evidence/green-after-fix.log`,
`tests=4 failures=0`, with `all 367 section references resolve`.

**Owning capability and requirement.** `documentation-ownership`, *The routing cost is measured* — it already
requires a routed section's cost to be measured, recorded and held under 12 000 bytes; this change conforms the
tree to it and adds no requirement, so the change declares `skip_specs: true`. The check that a reference still
resolves is the same capability's *A split section keeps its number and its citations* and stays untouched.

**Owning guideline section.** `AGENTS.md` "Documentation Map" (the routing table this change re-points) and
`guidelines/DesignCrossVariant.md` §8, whose index names §8a, §8b and §8c.

- LOOP-ROUTE: guidelines/DesignCrossVariant.md §8a

## What Changes

- `guidelines/DesignCrossVariant.md` — §8a's fault-isolation tail (base lines 151–212, five rules) moves
  **verbatim** into a new lettered sub-section **§8c "The fault isolation of host-mutating work"**, placed after
  §8b. §8 keeps its heading and its index sentence, which now names §8c beside §8a and §8b, and the document
  header is updated the same way. §8a keeps its heading and its remaining 6 815 bytes (84 lines) — the car host
  path, the surface and the label rules. No sentence is rewritten.
- `AGENTS.md` — the two rows that route `DesignCrossVariant.md` §8a now also name §8c and state its measured
  cost: `§8a 6.8 kB, §8b 3.0 kB, §8c 5.5 kB`.
- `guidelines/Design.md` — §8's pointer names §8c beside §8a and §8b.
- `tools/doc-routes.json` — the five rules the split moved are re-pointed from `§8a` to `§8c`, and §8c is added
  to the two routes that name the document's lettered sub-sections.

**Not breaking for a reader.** §8a's heading remains, so every existing citation of §8a still resolves, and the
moved rules keep their names, so the rule-reference form still resolves them.

## Impact

Additive to the documentation map; no compiled path and no runtime behaviour change.

- Affected files: `guidelines/DesignCrossVariant.md`, `guidelines/Design.md`, `AGENTS.md`,
  `tools/doc-routes.json`.
- Rollback: revert the four files. The split moves text rather than rewriting it, so a revert restores §8a's
  original shape with no migration.
- Gate: no Gradle task is owed — the structural checks for `*.md`, `AGENTS.md` and `openspec/**`
  (`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `bash tools/gen-feature-list.sh
  --check-classification`) stand in (`tools/loop/loop.conf`, `LOOP_GATE_SUITES`).

## Related, not in this change

The general bound over every routed section and the per-(document, section) sensor that enforces it are issue
`#197`'s; this change splits only the one section the item names.
