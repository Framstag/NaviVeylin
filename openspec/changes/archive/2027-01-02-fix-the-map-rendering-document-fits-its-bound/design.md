# Move §4's dated latency measurement into the rationale layer

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Root cause

`guidelines/MapRendering.md` is 32 080 bytes at HEAD, over the 32 000-byte bound `documentation-ownership`
"The routing cost is measured" sets for a document the routing table names. Every section is under the
12 000-byte section bound (the largest, §1d, is 10 282 bytes), so the excess is the document's own. The
document's own header routes history and measurements to `guidelines/MapRendering.why.md`, yet §4 carries a
dated measurement bullet — `**Measured on a physical phone 2026-12-26** … (0 pinned intervals against the
emulator's 29 %)`, seven lines — that belongs to the rationale layer. That bullet is the document's only
text whose layer is the rationale's, and lifting it is what brings the document under the bound.

## The ruler

A document's or section's cost is the byte count its lines carry (`documentation-ownership`, "The routing
cost is measured"). The document counts are the row's own:

```
$ SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh
```

the section table is one command, `bash tools/check-doc-routes.sh --sizes`.

| item | before | after |
|---|---|---|
| `guidelines/MapRendering.md` | 32 080 B (380 lines) | 31 504 B (374 lines) |
| §4 Render Coalescing / Throttling | 2 149 B (25 lines) | 1 573 B (19 lines) |
| the §4 measurement bullet | carried by `MapRendering.md` §4 | carried by `MapRendering.why.md` §4 |

## The single fix

Replace the seven-line bullet in `MapRendering.md` §4 with one pointer line, and carry the bullet verbatim in
a new `## §4 …` section of `MapRendering.why.md`. The rule bullet that precedes it
(`**Rule: The follow frame is requested BEFORE the overrun margin is exhausted** …`) is untouched, so the
rule, its refusal path and the §4 named rule in `tools/doc-routes.json` all stay as they are.

## Blast radius

No section, route, named rule or bound changes. `tools/doc-routes.json`'s named rule for §4
(`MapRendering.md §4 "The follow frame is requested BEFORE the overrun margin is exhausted"`) still resolves
because the rule bullet is untouched. `MapRendering.why.md` is a non-normative companion, read against its
base document and bounded by none of the document rows the `documentation-ownership` requirement declares,
so the added §4 heading introduces no new route and no new bound.

## Alternatives the evidence eliminated

- **Retune the 32 000-byte bound** — refused: the bound is the requirement's and the registry's
  (`tools/sensors/sensors.json`, row `document-size`), and the requirement states a document past it is the
  document's own condition. The item is filed to shrink the document, not the bound.
- **Split a section into lettered sub-sections** — not available: every section is already under the section
  bound, so the document condition would stand whatever the sections do.
- **Cut prose from the rule itself** — refused: §4's rule text is a named rule in `tools/doc-routes.json` and
  must keep stating its refusal path; a normative rule is not the excess. The dated measurement is the
  excess, and the document's own header already routes it to the rationale layer.

## Rollback

Revert the one commit; the two documents return byte-for-byte to HEAD, the row reads 32 080 bytes and
violation again, and the moved measurement is back where it was. No other file is involved.
