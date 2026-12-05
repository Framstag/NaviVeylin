# Proposal — the size column is read in linear time

## Why

`java:S8786` ("Regular expressions should not cause non-linear backtracking") holds **2 open findings** at MEDIUM
reliability in `osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapManager.java`, and both are
the same expression — `([\d.]+)\s*([KMG])` — compiled at two sites. Read from the analysis itself, not from the item's
summary:

```
https://sonarcloud.io/api/issues/search?componentKeys=Framstag_NaviVeylin&rules=java:S8786&resolved=false
total: 2
AaGtXdpH3f6_aqzNlF_G  line: 302  "Simplify this regular expression to reduce its runtime, as it has
                                 super-linear performance due to backtracking."  RELIABILITY/MEDIUM  OPEN
AaGtXdpH3f6_aqzNlF_H  line: 379  (same message, same impact, OPEN)
```

`line: 302` is the table listing's size cell (`parseDirectoryListing`, `sizeStr`), `line: 379` the pre-formatted
listing's line remainder (`parsePreformattedListing`, `rest`).

**Root cause, one sentence:** after `[\d.]+` matches a run of digits and dots, the greedy quantifier gives its
characters back one at a time looking for `\s*[KMG]`, so a size column that names no unit costs one backtracking step
per digit, and `Matcher.find()` pays that cost again at every start position inside the run — quadratically more work
as the column grows.

**The red test, on the base commit.** One case, parsing a table listing whose size cell is 80 000 digits and names no
unit: `BasemapManagerTest.testTableListingSizeCellWithoutUnitIsReadLinearly`. It fails on the base for the reason the
finding names — the wall clock, not an assertion about the parsed size — and the wall clock *is* the defect:

```
tests=28 failures=1  evidence/red-on-base.xml  (2026-12-05T04:24:57.653Z, ./gradlew :osmscout-client-java:test)
an 80 000-digit size cell that names no unit took 72419 ms to parse: the size expression backtracks over the run,
which is super-linear  (evidence/red-on-base.log)
```

Green with the one scan, same case set, the same 80 000-digit column:

```
tests=28 failures=0  evidence/green-on-change.xml  (2026-12-05T04:26:18.183Z, the suite's own 0.231 s)
```

**Why one case and not one per site.** The pre-formatted site cannot reach the size column in this tree at all:
`parsePreformattedListing` takes an archive's name from the text *between the href attribute's closing quote and the
next quote in the line* (`BasemapManager.java:339`, `:341`), and a real pre-formatted line carries no second quote
after its href, so the loop `continue`s before the size is read and the format yields no archive. That is a second,
independent defect of the same method and not this item's: a case written for it would be red for *its* reason and
would stay red after this fix, so it was removed rather than kept as a promise. The site still reads its size through
the one scan (`BasemapManager.java:362`), so the expression the analysis reported is gone from the file.

**Owning requirement:** `openspec/specs/basemap-discovery/spec.md` — "Probe basemap availability": the archive listing
is the probe's own source of a basemap's name, size and date, so how that listing is read is that requirement's
behaviour.

**Guideline:** `guidelines/BuildEvidence.md`, section 7 "Code coverage" is the row `AGENTS.md`'s Documentation Map
routes SonarQube Cloud work to (the analysis boundary, `sonar-project.properties`, `.github/workflows/sonar.yml`), and
`guidelines/BuildTests.md`, section 6e allows a test to read the wall clock as data while refusing a test that waits on
it — the shape this case takes.

LOOP-ROUTE: guidelines/BuildEvidence.md §7

## What Changes

- `BasemapManager.java`: the two `Pattern.compile("([\\d.]+)\\s*([KMG])")` sites (`:301`, `:362`) call one private
  static `parseSizeBytes(String)` (`:381`), a forward index scan whose work is one pass over the text. No expression
  backtracks, so neither site can be reported again.
- The size column's meaning is unchanged: the first run of digits and dots that is followed by optional ASCII
  whitespace and `K`, `M` or `G` is the value; a column that names none is `0`; an unparseable run is `0`, as the
  expression's `NumberFormatException` guard returned.
- One unit case asserts the linear read: the listing parses in under 2 s and the archive's size is `0`.

`surface: 2 expression sites replaced, 0 cases rewritten, 1 case added, 0 fixtures realigned — tools/look.sh
'\[\\d\.\]\+' --path osmscout-client-java/src/main/java names the two sites the analysis reported and, after this
change, none; tools/look.sh 'parseSizeBytes' names the one scan and its two callers.`

## Open decisions

None: one mechanism, one scan, two call sites, one rule.
