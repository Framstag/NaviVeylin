# Tasks — the basemap queries and the delete close the directory streams they open

- LOOP-ROUTE: guidelines/Design.md §12

## 1. The six sites

- [x] 1.1 `BasemapManager.getInstalledBasemapInfo`: the two walks become the resources of two `try` blocks
      (`BasemapManager.java:472`, `:483`), each computing its own value inside its block.
- [x] 1.2 `BasemapManager.isBasemapInstalled`: the listing that stops at its first match is closed with the query
      that opened it (`:511`).
- [x] 1.3 `BasemapManager.getInstalledBasemapSize` (`:533`) and `BasemapManager.deleteDirectory` (`:873`): the walk
      is the block's resource, drained inside it.
- [x] 1.4 `MapDownloadManager.cleanupDirectory`: the walk the partial-download cleanup drains is closed
      (`MapDownloadManager.java:277`).
- [x] 1.5 Verify: `tools/look.sh 'Files.list\(|Files.walk\(' --path osmscout-client-java/src/main/java` names ten
      sites in the module and every one of them is a `try` resource — the six this change closes and the four that
      already were (`BasemapManager.java:896`, `:922`, `:927`, `OSMScoutClient.java:171`).

## 2. The red case

- [x] 2.1 `BasemapManagerInstalledTest.theInstalledBasemapQueriesCloseTheStreamsTheyOpen`: the JDK's own open-descriptor
      count either side of a hundred rounds of the three queries, with one warm-up round so first-use costs are not
      read as a leak, and a skipped case on a platform that reports no such count.
- [x] 2.2 Verify red on the unfixed tree: `evidence/red-on-base.xml` — `tests=7 failures=1`,
      `100 rounds of the three queries leave 200 descriptor(s) open`, `2026-12-05T03:48:00.842Z`
      (`evidence/red-on-base.log`).
- [x] 2.3 Verify green with the six sites closed: `evidence/green-on-change.xml` — `tests=7 failures=0`,
      `2026-12-05T03:49:32.442Z` (`evidence/green-on-change.log`), run
      `./gradlew :osmscout-client-java:test --tests "com.framstag.libosmscout.client.BasemapManagerInstalledTest"
      -PforceTests --no-build-cache`.

## 3. What the case does not measure, measured

- [x] 3.1 Mutation: leave only the listing behind `isBasemapInstalled` unfixed — red with the same reading
      (`evidence/probe-only-list-unfixed.log`): the early-stopping listing is what the case measures.
- [x] 3.2 Mutation: leave only the two walks of `getInstalledBasemapInfo` unfixed — green, 0 failures
      (`evidence/probe-only-info-walks-unfixed.log`): a drained walk closes its own stream, so the case cannot
      measure those two sites, and `design.md` says so instead of implying otherwise.
- [x] 3.3 The delete arm's case was written, run against the mutated `deleteDirectory`, found green, and removed: a
      case that passes with the production change removed asserts nothing.

## 4. The rule

- [x] 4.1 `guidelines/Design.md`, section 12 "General engineering principles", gains the bullet that a handle the code opens
      is closed by the code that opened it, before it returns, with these two files as the measurement and the four
      already-correct sites as the module's own shape.
- [x] 4.2 Verify: `tools/look.sh 'a handle the code opens' --path guidelines/Design.md` names the bullet, and
      `tools/check-doc-routes.sh` reports no new refusal for the section `AGENTS.md` routes to it.

## 5. The gate

- [x] 5.1 `./tools/loop/gate.sh` run once from the change root, its tally quoted in the worker's report block; the
      compiled gate (`./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`) is the one this delta's compiled
      paths ask for.
