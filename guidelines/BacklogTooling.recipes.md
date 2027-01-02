# Backlog — procedure and recipes

This is the procedure layer of `guidelines/BacklogTooling.md`: the runs, commands and transcripts behind its
§9 and §10, read against the numbered section the base document carries. An anchor here names a section number
the base document carries; the base document states the rules, this companion the procedure that puts them into
practice. The backlog's own procedures are `guidelines/Backlog.recipes.md`.

## §9 The outcomes a run of a check writes, and the declared rows

```
outcome        present  -> file, or reopen the item this condition already has, or annotate it
               cleared  -> comment the measurement, close once the consecutive count is met;
                           with no open item carrying the identity, record it on the row's own
                           record issue, so a green check reaches the tracker instead of reading
                           as one that never ran (issue #257)
               failed   -> write NOTHING, fail the run loudly            (I6)
```

A row that measures a build reads a file, so **the pipeline that made the build publishes it**: `build.yml`
writes the gate's wall time, the per-module coverage summary, the build result and the package as one
artifact (`tools/build-inputs.sh`, the same script that refuses a registry naming an input nothing
publishes), and the checks' pipeline restores that record for the commit it examines before it selects a row
(`tools/fetch-build-inputs.sh`, exit 3 = the build has not finished, so a pending build reads as a skipped
run rather than four failed checks). The record is fetched with the workflow's own read-only token, with the
conclusion the build's run ended with reported beside it; every write to the tracker is still the
repository-scoped one. A red build cannot produce a coverage report — Kover's report task is skipped once its
tests fail — nor, if it fails earlier, the package or the timing record, so that record is partial by
construction. The rows that read the build's own outputs are therefore attempted only for a run that
concluded `success`; the rest run for any record, so **"the build is red" is exactly one row's verdict** —
`broken-main`, which reads the result record the publisher always writes — and no row reports a failure a
person would have to read as "the build was red, the check was fine".

One thing that record cannot carry is the wall time of the run that made it: a running job cannot read its own
step durations. So the record of the pipeline's own **job and step wall times** is the checks' fetcher's
(`tools/fetch-build-inputs.sh --jobs-record build/job-timings.json`), read from GitHub's post-run
`actions/runs/<id>/jobs` for the run whose artifact it just restored — the run's identifier and commit travel inside
it, so it cannot answer for another pipeline, and a fetch that did not ask for it writes none. `build-duration`
measures that record: **the wall time of its longest job**, under an absolute ceiling (one hour,
`comparison: greater-than`), with the claim naming that job's longest step, so an item says which step grew. An
absolute bound and not a multiple of the previous measurement, because a multiple needs one run to be worse than the
run before it and drift never is: the cache-off regression (#778) took `Build debug APK` from 50m10s to 1h49m while
every Gradle step stayed flat (623 s, 419 s, 344 s), and a row measuring one Gradle invocation filed nothing for two
days. The condition's identity is the job's own name, the bound is the row's, and a record inside it is a clear like
any other.

A pipeline the build does not own publishes its record the same way, under its own ready-ness. The scan
(`.github/workflows/sonar.yml`) writes `scan-result.json` at the workspace root — the run's result, the step that
broke and the command it ran — for every run, a red one included, and uploads it as the `scan-inputs` artifact;
`tools/build-inputs.sh --scan-result` is what writes it, so the path is the publisher's and `--check` pairs it
with the `broken-scan` row exactly as it pairs the build's own inputs. The path sits at the root because
`actions/upload-artifact` roots an archive at the least common ancestor of its `path:` list, so a single
explicit file is carried under its basename and restored at the workspace root: a record declared under
`app/build/` would be unpacked somewhere the row does not read. The checks' run fetches that artifact with the
same fetcher and reports a second ready-ness beside the build's, because a scan of the commit may still be
running: without it a scan that had never once succeeded filed nothing at all, for three runs (#751).

One row exists to watch the mechanism rather than the project: `stale-citations` reports the **count of
citations nothing accounts for**, measured by the resolver's own dry run — the items it reports unresolved plus
the ones a park before #281 left holding one — so a residue that grows — a repair that stopped reaching
something, a scheduled run that stopped happening — becomes a check's verdict instead of a surprise
(`stale-citation-resolution`, D6). The repair itself is a pipeline step, not a row: a row files,
comments on or closes *the issue it owns*, and a citation repair edits other items.

One row re-reads the tracker's own **per-item invariants**, because nothing scheduled did: `metadata-invariant`
runs `tools/issues/check-metadata.sh --live --json` — the command that owns the per-item half, so the row and a
person's hand run cannot disagree about what a drift is — and files one item per drifted item and per
disagreement, under that item's number and the rule it breaks. An item whose band label and stored marker
drifted apart therefore reaches the tracker as a verdict within a day, whoever wrote the edit (the pass,
a skill, a hand edit on the web UI), instead of waiting for somebody to remember the live mode; and so does an
item whose body keeps a settled state of its own (`roles.settledRecordMarker`) while its `status/*` label is not
one of `roles.settledStatuses` — the drift a citation park left behind, which made a tombstone read as work
(#683). It reports and
repairs nothing: which half of a drifted pair is the wrong one is a judgement, so dropping a stale label or
rewriting both halves together stays a person's edit. The row carries the pass's sixth invariant with the same
lifecycle: a child of a `roles.containerType` item that carries no issue type is a condition under the child's own
number, naming its container and the type it lacks — the shape that left nine children of one epic invisible under it
while every link was correct (issue #911) — and a client that cannot answer the type field reaches the row as a
condition of the document rather than as a clean tracker. The seventh invariant under the same row is an open
container no issue names as its parent, a condition under the container's own number (`container-no-children`): a
reshape that filed its children without linking them leaves the container looking empty while the loop refuses it as
work, and the condition closes itself once a child is linked or the container is closed. The row is the answer the owner recorded on #292
(2026-10-25, option 1 of three); the prevention it was weighed against — the refusal of a band label in
`update.sh` — landed later as the other half of the same root cause (issue #671): a call that names a
`prio/<band>` label carries the `--body` that leaves the pair intact — the band it adds is the band the
marker records, and a call that removes a band and adds none carries a body recording none — or is refused
with `band-label-unpaired`/`band-label-disagrees` (`tools/issues/lib.sh`, "the band pair"), and `create.sh`
writes no band at all, because the body it files carries no marker for one to agree with. A `--body` that
names no band label stays ungated, since seeing that its marker disagrees with the item's stored label needs a
read of the item; that write, and a hand edit on the web UI, are why this row still has work.

One row watches a source unit's **size**, because nothing else does: `hotspot` scores size × change count, so
a file nobody touches scores nothing however large it is — and because the score is a product, its bound sits
**above the largest file the row watches** (1 300 000 against `tools/loop/tests/loop-cases.sh` at 1 210 821
bytes, measured 2026-11-13), so crossing it takes at least a second change and *existing is not heat*: at the
old 5 000 bound 358 paths of this tree were past it, and one tick filed 337 items at one every six seconds
(issue #665). The row watches the tracked tree outside the change tree, the scope `source-size` carries and
for the same reason (issue #670): `openspec/changes/**` holds a change's prose and the evidence a run left —
a full device log, gate logs, screenshots — which no build compiles and no session reads, and the largest
blob this tree holds is such a log, so a row that watched it would have its bound fitted to a pile rather
than to the tree. The bound is the row's, so refitting it is one edit in `sensors.json`, and a tree that grows
a larger file than the bound reddens the suite that asserts it. What the refit leaves under the bound is a
file whose *single* change is no longer a condition, and heat is size × change count: at 1 300 000
`tools/loop/loop.conf` (89 237 bytes, 12 changes today) is inside the bound and takes 15 changes to be a
condition again.
`source-size` measures **lines per tracked file**
over `*.kt` and `*.java`, tests included, the native sources out and the change tree out — `openspec/changes/**`
holds a change's prose and the frozen copies it keeps as evidence, which no build compiles, so a copy a change
kept of the file it brought under the bound is not a condition (issue #670) — and files one item per path over
the bound: the path is the identity, so an item closes when that file drops under it. A recorded condition whose
path the tree no longer measures clears on its own identity and carries no line count rather than a number
nobody took. The number, the unit and the scope are the owner's recorded decision (2026-11-21: 1 000 lines, file
level, C++ out); the bound is the row's, so retuning it is one edit in `sensors.json`. It bounds a *file* and not a class: a file carrying
several classes is one condition here, and separating them needs a counter this tooling does not have.

Three rows watch a **declared package**, because the structure check cannot: the suite reads imports, so it proves
the ladder between the five kinds and nothing about a package's bulk or its cohesion (`Structure.md` §6).
`package-extent` measures the **production files of one row** of `architecture/structure.tsv` — tests out, for the
reason `source-size` states and the check's own ceiling gives — and files one item per `(module, package)` over 15,
which is the same ceiling `DeclarationRules.ROW_EXTENT_CEILING` enforces in the gate; the row is the cross-check
between two gate runs, and a granted row is granted in `architecture/baseline.tsv`, not in the row. `package-blob`
and `package-flat` measure the **largest connected component** of a row's same-package reference graph, from above
(0.85) and below (0.60): file A depends on file B when A's text carries B's declared top-level type name, which is
the edge Kotlin's same-package visibility leaves without an import to read. The file floor is the metric's own
emission guard and not a second comparison — the engine's four comparisons are `greater-than`, `below-floor`,
`boolean` and `baseline-multiple`, the row's `comparison` names which one it is read under, and the completeness
check refuses a row that names none of the four, so no script's default can decide a bound (`BacklogTooling.md` §9),
which is why a *floor on files* is declared as the row's `minFiles` field (20 for blob,
15 for flat) and a row below it is silent rather than healthy. The module-to-source-directory map is the row's
`roots` field (`module=path[+path]`, space-separated) for the same reason an engine names no project value: a
hard-coded `core/src/main/java` would be this project's directory, and `tools/check-portability.sh` refuses it; a
row whose `roots` name no module directory of the tree reports `error-no-roots` and files nothing, so the missing
map is a failed check rather than a clean one. Measured on the tree this landed on (2026-12-07, five conditions):
`:auto` 85 files, `:core` 52, `app.platform.map` 38, `app.data` 30, `core.mapsource` 20, and three blob shares at
or above the floor — `core.mapsource` 1.000 (20 of 20), `app.data` 1.000 (30 of 30), `:auto` 0.976 (83 of 85).

Three rows bound **what a session must read before it works**, because nothing did (issue #197):
`routed-section-size` measures every section the routing table names — the pair (document, section) is read
out of `AGENTS.md`'s own Documentation Map, so a section the table stops routing stops being a condition
without an edit to the row — `routed-row-size` measures the sections one routing row names, summed (issue
#1354), because a row that names fourteen sections at three thousand bytes each is legal one section at a
time and forty-two thousand together — and `entry-document-size` measures the entry document itself, which
every session is handed before it reads anything else. A section's cost is the byte count of its lines from its `## ` heading
through the line before the next one; the line count is reported beside it and a bound is read in lines too, at
80 bytes/line (12 000 bytes ≈ 150 lines), because a document's size is thought of in lines. A section, or a
document, the table does not route is not part of the start cost and is never a condition. The identity is the
document and the section (the path for the entry document, the row's own first cell for a routing row), so one
over-long section is one item that
closes when that section shrinks; a recorded condition whose pair the table no longer routes clears on its own
identity and carries no byte count. The unit, the three bounds (12 000 bytes per routed section, 20 000 bytes
per routing row, 32 000 bytes for the entry document) and the exclusion are the owner's recorded decision
(2026-10-27), and each bound is its own
row's, so retuning one is one edit in `sensors.json`. Measured on the tree this landed on, the bound convicts
eight sections — `UI.md` §1 (25 206 bytes) and `UIPhone.md` §8 (19 681), `MapRendering.md` §1 (22 592), `UIPhone.md` §7a (13 102),
this §9 (15 389 bytes), `Design.md` §5 (12 781) and §8 (12 058), and `Build.md`
§7 (12 052) — which is exactly the silent erosion the row exists to make visible.

The routing table has one condition of its own, and it is not a row because it files nothing:
`tools/check-doc-routes.sh` reports a row that names a lettered sub-section of a document and states no cost, and
`tools/check-doc-routes.sh --sizes` prints the cost of every section of every document the table names, routed or
not, so the figure a row restates has a measurement it can be compared with. That measurement is a comparison and
not a presence (issue #712): a figure written after a lettered reference must equal that section's cost in kB of
bytes/1000 rounded to one decimal, a range must state the cheapest and the costliest of the lettered sections the
row names, and a figure a row writes as a past measurement (`against 23.2 kB for §2 before the split`) is not
compared at all — a disagreement is reported with the row, the reference and both numbers. The bound a cost is
held to is still the row's, never this check's.

One row watches **what the loop's own children cost**, because nothing did: `loop-spend` runs
`tools/loop-spend.py --quiet` over `.pi/issue-loop/items` and measures the **duplicate-read share** of the reads
it counts — the share of a session's file reads that repeat a path it already had, 2 847 of 6 021 (47 %) over the
archive on 2026-10-28 — and files when it stays past 60 % for two consecutive days. It is a *ratio* and never a
total: items/day fell 32 → 5 and returned to 31 while per-item cost went 10.65 → 18.96 → 10.24 Mtok on the same
days, so a total fires on a quiet week and stays silent through a regression, while the share of counted reads
cannot move with how many items a day carried. The bound sits six points above the measured ceiling (41 → 48 → 54 %
per day) so it fires when the archive passes its own worst day rather than at it. The archive is machine-local and
gitignored, so the pipeline has none: an absence is a **`clear` under a second identity** (`kind=stream-absent`,
with `no-archive`, `no-items` or `no-reads` as the measurement) and therefore lands on the row's record issue and
nowhere else — it can neither file a false condition nor clear a real one — while a stream that exists and cannot be
read is still an `error`, so a tool whose output shape changed fails loudly instead of reporting a calm zero. What
it cannot do is decide whether a share that rose is a regression or a week of harness work; that is the reader's
judgement, on the comment the row leaves.

One row watches **the branches the run keeps**, because nothing did: `stale-branch` walks
`git for-each-ref` over every ref the repository carries, asks `loop_unlanded_commits` — the reading
`worktree.sh prune-landed` removes a branch by — which of them the base still does not carry, and measures the
**age in days of each kept head**. The row's subject is the branch and its identity is the branch's own name
(`fingerprint: ["branch"]`), because the act is per branch: land it or delete it. It closes a row by itself when the
branch is gone or its patch has landed, and it files a branch whose name carries no item number, naming that fact
rather than skipping it. The bound is **7 days**: measured 2026-12-17 over this repository, 56 branches the base did
not carry were at most 14 days old and the 17 whose patch had landed were at most 6 days old, so a kept branch a
week old has outlived every branch this repository has landed — two rows fire on that measurement on the day the
row landed. The sensor never deletes a ref; `prune-landed` remains the only writer.

One row watches **whether upstream has moved past the submodule's pin**, because nothing did: `libosmscout-lag`
reads the gitlink with `git ls-tree HEAD` (no submodule clone) and asks GitHub's public `compare` endpoint for the
commits upstream's branch carries that the pin does not (`ahead_by`). The measurement is that count, and the bound is
**any drift** (`threshold: 1`, `comparison: boolean`) rather than a lag: the pin is deliberately a merge commit, so
after an update lands it is not upstream's head, and a count of zero is the clear that says the update landed —
where a lag bound would ration when the update happens and a days-behind bound would fire during an upstream quiet
period when there is nothing to merge. The row declares its own recurrence bound (`k: 100`, about two years at the
observed weekly cadence) because its condition returns as a matter of course after every update: at the registry's
3 the fourth routine cycle would escalate ordinary maintenance to a person as a design problem. Measured when the
row landed: the pin was `7c449bf66`, upstream `master` was `9fd3a1e62`, and the count was 40 commits the pin did not
carry (2026-11-04). An unreadable answer — a failed request, a refusal, a server error, or a pin upstream does not
carry — is an `error`, never a zero, and the pipeline runs the row for a red build too because drift does not
depend on the build's verdict.


## §10 Portability — the engine and the project

```
engine, copied unchanged            the project, adapted
  the gate, the taxonomy reader       tools/tooling.json      repo · allowlist · reserved labels ·
  identity and dedup                    · vocabulary values · the engines' roles ·
  the verbs, the closure rules          · bounds · band edges
  the loop's phases and refusals      sensors.json            commands · cadence · bounds · counts
  the metadata pass                   loop.conf               the agent command · the skills the
  the checks' runner and guards         · worker uses · the gate command ·
                                        · the submodule a worktree checks out ·
                                        · the branch every item descends from
                                      the source adapter      the one-time record format of THIS project
```

One quantity is declared once. A row whose bound is the run's own ceiling does not copy the number into
`sensors.json`: the engine requires a numeric `threshold` per row, so the row's `cmd` is a project-side reader
(`tools/pr-open-count.sh`) that takes the ceiling from `loop.conf` and hands it to the engine's condition script,
and the finding the row emits names the bound it compared, so the item it files carries the number the run
declares (issue #1629). A ceiling the reader cannot read is the engine's third outcome, never a pass.
