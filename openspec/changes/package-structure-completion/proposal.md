# Proposal — the package structure is completed, and the metrics that keep it so

## Why

`package-structure-as-five-kinds` declared five package kinds and gave the suite a ladder between them. It
left the granularity of a row out of scope on purpose, and `guidelines/Structure.md` §6 states the
consequence in one sentence: the suite "proves the ladder between kinds, never cohesion inside a package",
because a reference inside one package emits no import for the check to read.

The tree measured on 2026-12-07 shows what that leaves:

- `:auto` `com.naviveylin.auto` — declared `shell`, **85 files / 18 900 loc**, and 80 of the 85 files sit in
  one connected component: a blob, not a package.
- `:core` `com.naviveylin.core` — declared `concept`, **52 files / 5 600 loc**, 6 disconnected clusters with 18
  files referenced by nothing, and 8 of its files declare an `interface`, which the taxonomy places in
  `port`, not in `concept`.
- The rest of the bulk: `app.platform.map` 38/15 966, `app.data` 30/3 872, `core.mapsource` 20/2 319,
  `core.platform` 15/2 291.

No sensor sees this. `source-size` bounds a *file* (1 000 lines); the `package-size` row measures the *APK*.
A package can double in files with every check green — which is how both packages above grew without a single
verdict. Issue #838 records the mechanism and is the epic this change is filed under; #867–#873 closed its
first-generation children and stated they are "not a fix for intra-package cohesion".

## What changes

- **Two sensors, one subject: a declaration row.** `package-extent` (files per row, greater-than) and
  `package-cohesion` (largest-component share per row: `package-blob` above the floor, `package-flat` below
  it). Fingerprint `(module, package)`, so an issue names the row it is about and closes when that row splits.
- **Two structure-check rules.** A row's extent over the ceiling fails unless `architecture/baseline.tsv`
  carries a row-subject entry, and that entry is refused as *stale* the moment the row measures at or below the
  ceiling — a grant cannot outlive the split it funded. A `concept` or `feature` row that declares an
  `interface` fails; an interface is a port.
- **`:auto` is split into ten `shell` packages** — host, render, surface, map, navigation, search, favourites,
  details,
  addressbook, settings — with nothing left at the module root. Option C of the three the design weighs: no
  rule is weakened, and each package can be promoted to `platform/<name>` by a later change once the seam it
  would import exists in `:core`.
- **`:core` leaves the `concept` blob in five packages** — `core.port` takes the interfaces, and geometry,
  follow, guidance and diagnostics each take their own, with the framework-facing providers joining the
  declared `core.platform` row.
- **Every move is a declaration edit and an import rewrite.** No behaviour changes; every task's verification is
  the structure report's figures and the suites that reference the moved symbols.

Breaking: package names change, so any out-of-tree consumer of `com.naviveylin.auto.*` or
`com.naviveylin.core.*` breaks. Rollback: the change is a set of package moves with no semantic edit, so each
slice reverts with `git revert` of its own commit and the declaration row it adds.

Affected documents and specs: `openspec/specs/package-structure/spec.md` (two ADDED requirements),
`openspec/specs/backlog-sensors/spec.md` (one ADDED requirement), `architecture/structure.tsv`,
`architecture/baseline.tsv`, `tools/sensors/sensors.json`, `guidelines/Structure.md` §3–§6,
`guidelines/BacklogSensor.md` (the row it documents), `AGENTS.md` (Documentation Map row for the structure
figures), `openspec/specs/architecture-test-suite/spec.md` (figures only, no requirement moves).

surface: 2 rules and 1 baseline subject added to `:architecture`, 3 sensor rows added to
`tools/sensors/sensors.json`, 52 + 85 source files moved into 14 new or changed packages, 2 spec deltas —
`jq -r '.rows | length' tools/sensors/sensors.json` → 20 before, 23 after; `grep -cE '^[a-z]'
<(grep -v '^#' architecture/structure.tsv)` → 43 before, 56 after; `./gradlew :architecture:test --tests '*Structure*'`
green with 3 baseline entries and 0 stale