# Design — one forward scan reads the size column

## Root cause

`([\d.]+)\s*([KMG])` is compiled at `BasemapManager.java:301` (a table listing's size cell) and at
`BasemapManager.java:362` (a pre-formatted listing's line remainder since the href) — `:302` and `:379` in the base
the analysis read. `[\d.]+` is greedy: on a column of `n` digits with no unit letter it consumes the run, then gives it
back one character at a time testing `\s*[KMG]` — `n` backtracking steps for the one attempt that starts at the first
digit. `find()` does not know that, so it retries at every start position inside the run, and the total work is
`n + (n-1) + … + 1 = n²/2`. That is the non-linear backtracking `java:S8786` reports, and it is why both sites carry
the same finding. Measured on the base with an 80 000-digit column and no unit: **72 419 ms** for one table listing
(`evidence/red-on-base.xml`), against **0.231 s** for the whole suite once the scan replaces the expression
(`evidence/green-on-change.xml`).

## The single fix

One private static method, called by both sites (`BasemapManager.java:381`):

- `parseSizeBytes(String)` walks the text left to right. At a digit or `.` it takes the whole run, skips ASCII
  whitespace, and reads `K`/`M`/`G` from the next character; anything else means the run names no unit, and the scan
  resumes *after the run*, not one character into it — the answer for every start inside a run is the answer for its
  first character, which is what makes one pass exact.
- The value is `Double.parseDouble(run)` scaled by 1024, 1024² or 1024³, cast to `long` as before.
- `0` when no unit is found, `0` when the run does not parse (the old `catch (NumberFormatException)` kept the initial
  `0` and stopped searching, which this keeps).

No `Pattern` is compiled for the size column any more, so neither site can be reported again — a rewrite of the
expression, possessive quantifiers included, would still leave `find()` retrying inside the run and so still leave the
`n²/2` scan. `Pattern`/`Matcher` remain in the file for everything else (`:175`, `:187`, `:253`, `:262`, `:272`, `:286`,
`:351`), and none of those reads a size column.

## Blast radius

One file (`osmscout-client-java/src/main/java/com/framstag/libosmscout/client/BasemapManager.java`): two call sites
lose their matcher and `switch`, and three methods are added (the scan and two character predicates). Both parse paths
are covered by existing cases — `testParseDirectoryListingSizes`, `testParseDirectoryListingNames`,
`testParseDirectoryListingDates`, `testParseDirectoryListingReturnsTarGzOnly`, `testArchiveSizeHuman` — which stay
green unedited, and the new case is the only new test.

## Rollback

Revert the commit: the two sites come back with their expression and the new case fails again, which is the state the
item describes. Nothing is persisted, so no migration is owed.

## Alternatives the evidence eliminated

- **Possessive quantifiers** (`([\d.]++)\s*+([KMG])`) — removes the backtracking but not the scan: `find()` still
  restarts inside the run, so the column still costs `n²/2` and the rule may legitimately report it again. Rejected
  because the fix has to be provable, not probable.
- **Anchoring / `region()`** — the value may sit anywhere in the cell, so an anchor would drop matches the current code
  reports.
- **A stricter expression** (`\d[\d.]*`) — same shape, same scan; the cost is `find()`'s, not the class's.
- **Sizing the input instead of the code** (truncating the cell before matching) — changes what a listing may state,
  which the requirement does not ask for.

## The guideline this change owes nothing

`guidelines/BuildEvidence.md`, section 7 "Code coverage" is the map's row for SonarQube Cloud work, and it already
states the boundary this item was found inside — the scanner's reports are imported and the analysis is the consumer
(`sonar-project.properties`, `.github/workflows/sonar.yml`). Nothing in that section is false today and nothing about
it changed: the defect was a Java expression, not a rule the document states wrongly. So this change owes that section
no edit, and it writes none; the guideline the *test* follows is `guidelines/BuildTests.md`, section 6e, which allows a
case to read the wall clock as data — the shape the new case takes, already stated there.

## Why the pre-formatted site carries no case

`parsePreformattedListing` reads an archive's name from the text between the href attribute's **closing** quote and the
next quote in the line (`BasemapManager.java:339`, `:341`), so a real pre-formatted line — one quote pair, `<a
href="basemap-260223.tar.gz">basemap-260223.tar.gz</a> …` — ends in `continue`: `quoteEnd` is `-1`, no archive is
created, and the size column is never read. Measured directly: both a bare and an icon-prefixed pre-formatted line
report `quoteEnd=-1 -> continue (no archive)` (the item's scratch directory, `probe.java`).

So a case reaching the pre-formatted site must first repair that quote scan, which is a different mechanism from the
one this item names, and it is named here rather than fixed here: this change replaces the expression at that site (so
the reported expression leaves the file) and leaves the quote scan as it is. The delta's SHALL is stated over the size
column rather than over a format, because both formats read their size through the one scan; only the table listing's
site is asserted by a case, and this section is the reason.
