# `guidelines/Logging.md` carries no tracker provenance

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `52f7c07a38f5d6995eb9cf803f3c3f0702d67097` (2026-12-26). The
`doc-context` row's `normative-purity` scope reports, one condition per `(document, token)`:

```
$ SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_ROOT=. \
    bash tools/sensors/metrics/doc-context.sh 2>/dev/null | grep '"document":"Logging"'
{"document":"Logging","token":"measured","fingerprint":"5975dd7288948ed1a035b468688070d36a51db2fab884d3f5f3c7cf7e32cb3ad","measurement":"52","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/Logging.md line 52 carries a measured the normative layer must not hold — move it into guidelines/Logging.why.md or guidelines/Logging.recipes.md"}
{"document":"Logging","token":"issue","fingerprint":"1a04050921ea31b3733f7ff262fb812ba84c97acf3df939c0fc12c905048dfba","measurement":"81","verdict":"violation","baseline":"","title":"the normative document carries rationale or procedure","claim":"guidelines/Logging.md line 81 carries a issue the normative layer must not hold — move it into guidelines/Logging.why.md or guidelines/Logging.recipes.md"}
```

This change owns **only the `issue` condition**, fingerprint `1a040509…`, filed as tracker item #1700. The
`measured` condition (fingerprint `5975dd72…`, line 52) is a second `(document, token)` condition tracked apart
from this item and is left as it stands.

The item's recorded measurement was line 81; the census prints one site:

```
$ tools/look.sh 'issue #' --path guidelines/Logging.md
LOOK: 1 matches in 1 files of .../guidelines/Logging.md for 'issue #'
guidelines/Logging.md:81:  for a run fact is one of these rows** (issue #907): a site that printed without recording failed the suite
```

**Root cause, one sentence.** `guidelines/Logging.md` section 2 states the rule that every line the engine prints
for a run fact is one of the declared rows beside the tracker issue and the failing site that motivated it —
`(issue #907)` at `guidelines/Logging.md:81` — so the normative layer carries provenance the requirement
`documentation-ownership` "A guideline document carries one kind of text" puts in a companion.

**Owning capability and route.** `documentation-ownership`; the row that checks it is the `normative-purity`
scope of `tools/sensors/metrics/doc-context.sh`, declared in `guidelines/BacklogTooling.recipes.md` §9 — hence the
route above.

**Surface.** `tools/look.sh 'issue #' --path guidelines/Logging.md` prints `LOOK: 1 matches in 1 files`: one site
to remove, one companion to receive it, and no case or fixture asserts the text. surface: 1 site removed, 1
companion line added — `tools/look.sh 'issue #' --path guidelines/Logging.md`.

## What Changes

- `guidelines/Logging.md`: the section-2 rule sentence loses the `(issue #907)` provenance clause and the
  `driver#everyPrintOnlySiteIsConverted` failure it explains; the rule statement itself is unchanged.
- `guidelines/Logging.recipes.md`: the same provenance is recorded under the `## §2 Native log integration
  (NaviVeylin side)` anchor.
