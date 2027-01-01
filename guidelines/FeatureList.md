# Feature-List Guidelines — the generated catalogue, the release notes and the store listing

How the user-facing feature catalogue, the release notes and the store listing are derived from the shipped
specs, what may keep them honest, and why nothing in them is hand-written.

This document owns the rules; the measurements that proved them, and their rationale, are in
`guidelines/FeatureList.why.md` §4. The facts — where the tool lives, how to run
it — are `AGENTS.md` "Documentation Map"; the behaviour contract is the capability specs
`openspec/specs/spec-feature-index`, `feature-list-generation`, `release-notes-generation` and
`store-listing-rendering`.

**Maintenance rule** — when a change supersedes a convention here, update this document in the same change. A
rule in this document names the case that enforces it; a rule with no such case does not belong here.

## 1. What the three documents are

`FEATURES.md`, `RELEASE-NOTES.md` and `STORE-LISTING.md` live at the repository root and are generated, never
written.

- **Rule: an entry is a keyword and a short paragraph, one per selling point.** The catalogue leads with a
short bold keyword a reader scans for (*Works without a connection*, *Know which lane to be in*) followed by one or
two sentences.

```
- **Works without a connection** — Download the maps you choose and keep them on the device, even when the network
  fails. Downloads show progress and report errors instead of silent failure.
  <!-- cap: map-download-ui#Download progress shown -->
  <!-- cap: basemap-ui#Basemap state shown in the map manager -->
```

- **Rule: the catalogue is a pitch, not an inventory.** The document publishes only what the **shortlist**,
`tools/feature-list/highlights.json`, says is worth reading about — one entry per selling point, and nothing else,
however user-visible a capability may be. That file, not the spec set, decides the document's content: adding a
capability to it is how a feature reaches the page, and leaving one out is how the basics stay off it. A run
**fails** when a selling point reaches no entry, and it reports — without failing — a selling point whose specs
have all left the shipped set, the same way a stale classification entry is reported.

The target is fifteen to twenty-five selling points for a product of this size. If the shortlist grows towards one
entry per capability, the document is becoming a specification again.

Cases: `shortlist: a capability outside the shortlist fails the run`, `gates: an unreached selling point fails the
run`, `shortlist: an entry spanning two selling points fails the run`, `catalogue: a shortlisted-away capability is
not published`.

- **Rule: one entry is one selling point, and it is short.** An entry's capabilities all belong to one
  highlight, its
keyword is six tokens or fewer, and its paragraph is **at most 320 characters** — one or two sentences, read in one
glance. The run fails above the bound and names the length, which is what stopped the first attempt at this
document from turning into 239 one-line entries, and the second from turning into 19 paragraphs of nine hundred
characters. Both bounds hold for the entries a run composes **without** a model as well: that mode builds an entry
out of the capabilities' own requirement names, so it shortens a name to the keyword and paragraph shape rather
than printing it whole and being refused by the same gate.

Cases: `length: an over-long paragraph fails the run`, `length: a short paragraph passes`,
`length: a mechanical catalogue entry is composed inside the bound`,
`length: a mechanical release-note entry is composed inside the bound`,
`gates: an entry with no bold keyword fails the run`, `gates: a keyword longer than six words fails the run`,
`gates: a keyword word the cited specs lack fails the run`, `density: one entry per capability fails the run`,
`density: a merged area passes`, `catalogue: the report states the density it achieved`.

**The three documents themselves:**

- `FEATURES.md` is a **living document**: every run rewrites it whole, its areas are ordered by the area
  catalogue, and with identical inputs two runs produce byte-identical bytes. It must never be edited by hand —
  the next run would silently discard the edit.
- `RELEASE-NOTES.md` is **derived, not accumulated**: one entry per release version, replaced in place when the
  same version is generated again, entries ordered newest first. A version whose changes are all internal gets
  no entry and a verdict saying so.
- No document carries a date or time. A "generated on" line would make the byte-identity rule unsatisfiable
  and would turn every run into a diff; where a document must be anchored in time, the release **version** is
  the anchor, and it is an input.

Cases: `regeneration: two runs produce the same file`, `catalogue: no generation timestamp`,
`notes: re-running a version replaces its entry byte for byte`.

- `STORE-LISTING.md` is **derived from the same entry, and fitted to the field it is pasted into**: one section per
  release version, its changes ordered by user impact, and at most the budget in characters. The order is the
  shortlist's: a change whose first cited spec the shortlist names is one a user can see or feel, and it ranks above
  one it does not; the entry's own order settles each group.
- The budget is `listing_budget`, declared in `tools/gen-feature-list.sh` beside `maxpara`, **500 characters per
  entry** — the store field's limit, recorded with the item that asked for the document and not measured in this
  tree. It is per entry because one entry's areas cannot sum to one field.
- **Rule: a bullet the field cannot hold is trimmed, or summarised — never cut and never dropped.** A bullet that
  does not fit whole is shortened to its whole leading sentences; a `<!-- cap: … -->` comment is emitted complete or
  not at all, so a source marker is never truncated. The changes that then do not fit are summarised under one bullet,
  *General improvements and optimisations*, carrying the count they stand for, and that bullet makes room for itself
  by taking back the last change it can.
- The listing publishes the **gated** prose: it is rendered from the release note's own entry, after the gate has
  accepted it, so no model composes a second document.

Cases: `listing: the budget is declared by the tool`,
`listing: an over-budget entry is trimmed at a sentence boundary`,
`listing: an over-budget entry is trimmed at a sentence boundary (the sentence that fits is published)`,
`listing: the trim publishes no sentence the field cannot hold`,
`listing: every published bullet ends at a sentence boundary`,
`listing: a trimmed bullet keeps its source comment whole`,
`listing: the listing leads with the shortlisted change`,
`listing: a change the shortlist does not name is still published when it fits`,
`listing: a change that does not fit is summarised not dropped`,
`listing: the summarising bullet counts the changes it stands for`,
`listing: the summarised version still fits the budget`,
`listing: the listing is fitted to the budget the tool declares`,
`listing: the listing states the budget it was fitted to`,
`listing: re-running a version replaces its section byte for byte`,
`listing: a version with no entry writes no listing`,
`listing: a version with no entry writes no section`.

## 2. The shipped set is `openspec/specs/`

A capability is published when, and only when, a change that introduces it has been archived: archiving moves
its capability specs into `openspec/specs/`. That directory is therefore the product's shipped surface, and the
catalogue needs no "is it released yet" filter. An in-flight change contributes nothing to it — the classification
is the one judgement that reads an open change's delta ahead of the archive (§4).

Cases: `keys: an in-flight change contributes no key`.

Consequence for a change author: **archiving a capability is what publishes it.** A capability spec left in a
change directory is invisible to the catalogue, and an unimplemented feature entry is not published at all — nor
is an issue of the tracker, which is not an input to the catalogue.

## 3. One capability key identifies one requirement

- **Rule: one capability key identifies one requirement.** The index derives one key per requirement of each
  shipped spec, written `<spec-id>#<Requirement name>`. That key
is the unit of everything downstream: the delta, the coverage check, the source marker on every bullet, and the
rename detection.

The delta compares **requirement text**, never spec bytes. A spec's `## Purpose` may be reworded, its formatting
changed, or a scenario rewritten without the catalogue being regenerated: only a change to a requirement's own
text counts.

Cases: `delta: a prose-only edit is not a change`, `delta: a requirement text edit is a change`,
`delta: an added requirement is an addition`.

## 4. The classification is the only human judgement, and an unclassified spec stops the run

`tools/feature-list/specs.json` names every shipped spec id exactly once, with the feature area it belongs to,
whether it is user-visible, and the surfaces it is available on (`phone`, `car`, or neither for something that
is not a surface at all, which is legal only for an internal spec). `tools/feature-list/areas.json` holds the
area catalogue: id, heading, order, and which single area is the car platform's own.

Three things a reader must know about the classification:

- **Rule: a spec id that neither file names fails the whole run and writes nothing.** The failure names the id,
  and the
  fix is one line. Publishing an unclassified capability, or silently dropping one, are both worse than a red run.
  The ids the gate demands are the shipped set **and** the capability ids an open change's delta specs introduce
  (`openspec/changes/<change>/specs/<capability>/spec.md`), so a line the archive would have owed is due while the
  change is still open. Two entry points run the widened check: the loop's gate maps any `openspec/*` path to
  `--check-classification` (`tools/loop/loop.conf`), and the CI classification step names the id on the pull request
  that introduces the delta. The archive step itself does not call
  it: that skill is generated by the OpenSpec CLI and is not versioned here.
  `openspec/changes/archive/` is history and is not read: an archived change's capability has either shipped,
  which the shipped set names, or was retired from it.
- **A stale entry — an id the classification names that is no longer shipped — is reported without failing.**
  It is not demanded of the catalogue either: coverage is measured over what is still shipped, and a stale
  shortlist entry follows the same rule (§1). A line added ahead of the archive is a **second** state, reported as
  its own: it is *pending* — an id an open change's delta introduces, which the archiving move publishes — and it is
  neither stale nor a failure.
- **`userVisible` is a property of the spec, not of each requirement.** A user-visible spec may contain a
  requirement that describes plumbing, and not every one of its requirements needs a bullet: which of them a
  bullet mentions is the phrasing step's editorial call. A user-visible *spec* that no highlight names is not a
  coverage failure either — §1 has the shortlist decide what is published — so the coverage gate fails only when
  a selling point the shortlist does name reaches no entry.

Cases: `gate: an unclassified shipped spec id fails the run`, `gate: an unclassified spec id writes no document`,
`gate: a capability an open change introduces must be classified`, `gate: the unclassified open capability is
named`, `gate: the open change that owes the line is named`, `gate: an archived change's delta is not read`,
`gate: a classified delta passes before it ships`, `gate: a stale classification entry does not fail the run`,
`gate: a delta-only classification is reported as pending, not as stale`, `gate: a delta-only classification is not a
stale entry`, `mutation: the classification's two sets and their counts are held by a record set`,
`gate: a user-visible spec with no renderable surface fails`, `gate: not exactly one car-only area fails the run`.

- **Rule: a capability is classified in the change that writes its delta.** A change that introduces a
  capability classifies it in that same change — when
it writes the delta spec, not when it archives. `.pi/skills/feature-list` and the tool both tell you the id when
it is missing, and the tool names the open change that owes the line. When the change's own child misses it, the
row is the gate child's: `tools/loop/prompts/worker-gate.md` step 2 adds it in the completion that stands before the
gate, because that child is the last one that may write the tree the gate measures, and no phase after it may.

## 5. Car support is a tag; the car platform has one area

- **Rule: car support is a tag, and the car platform has one area.** An area states the surfaces its
  capabilities are available on, taken from the classification. A capability
available in the car appears once, under its own feature area, and is not repeated in a car-only section.
`In Your Car` exists only for capabilities whose *subject* is the car platform — how the app appears, starts and
behaves in the car — not for every capability that happens to run there.

Consequence: `auto-search` belongs under *Search & Destinations*, not under *In Your Car*; `android-automotive-os`
belongs under *In Your Car*, not under *Settings*.

Cases: `catalogue: a dual-surface capability tags both surfaces`, `catalogue: the car-only area is rendered under
its own heading`, `catalogue: a dual-surface capability appears once`.

## 6. The prose gates, not a reviewer's memory

Phrasing is the only part of the pipeline a language model touches, and it is constrained by gates that fail the
run and write nothing. `tools/feature-list/gate.awk` holds them; it can be read and run on its own.

| gate | what it refuses | what it only reports |
|---|---|---|
| source marker | a bullet carrying no key; a key whose spec does not exist or is not user-visible | — |
| coverage | a selling point that no entry reaches | — |
| figures | a bullet stating a figure that appears in none of the specs it cites | — |
| words | — | the rarest content words of each area that appear in none of the specs their bullet cites: at most `max_words`, once per word, with the count of those not shown |

- **Rule: a source marker holds one key per line.** One key per line, repeated per key:

```
- **Works without a connection** — Download the maps you need and keep them on the device.
  <!-- cap: basemap-download#Basemap archive downloaded -->
  <!-- cap: basemap-ui#Basemap state shown in the map manager -->
```

One key per line, not a comma-separated list: requirement names in this project contain commas, so a grouped
list could not be told apart from a name. An entry may wrap its paragraph over several lines; the gate reads the
whole paragraph, its keyword and its markers as one entry.

An entry whose subject has **left the shipped specs** — a removal in a release note — is held to the marker and
the keyword-shape rules but not to the vocabulary of the current specs, because the specs no longer contain what
it names; its source is the baseline snapshot. Otherwise a removal could never be written down.

The word report is deliberately not a gate. It answers "is there a claim here the run cannot settle?" — a
reviewer reads it; it must not fail a run, because the phrasing of a true statement legitimately introduces words
the specs do not use. The figure gate is the opposite: a figure that no cited spec contains is a false claim, and
a bullet of that kind is a defect, not a judgement call.

Because it is read, the report is **bounded and ranked**, not exhaustive: the per-bullet check is intact, and what
is bounded is what the report *shows* of it. Per area (each `## ` heading of the catalogue; a release note is one
document) the gate shows at most `max_words` — declared in `tools/gen-feature-list.sh` beside `maxpara`, 10 today —
of that area's unverifiable content words, the **rarest first**: a word no spec of the project contains outranks one
a single spec contains, ties alphabetically. Each word is named once per area with the first bullet that used it,
and one line per area states how many words it found, how many it showed and how many it did not show.

That shape is the requirement, not a convenience: the first real generation produced **352** `unsourced word:` lines
for 225 bullets, which buried the very mismatch the report exists to surface. A report nobody reads is a check
that
does not exist, so the cap keeps the strongest candidates — the words the project never uses — and states the rest
as a number.

Cases: `gates: the keyless entry is named`, `gates: an invented figure fails the run`, `gates: the unsourced word
is named`, `gates: the report does not stand in for the figure gate`, `gates: a fully sourced bullet is not
reported`, `gates: the word report's cap is declared by the tool`, `gates: the word report shows no more than its cap
in one area`, `gates: the word report counts the candidates it did not show`, `gates: the word report names the
rarest word first`.

## 7. Only dirty areas are regenerated, and the prompt is the cache version

An area is regenerated when the set of specs belonging to it changed, when the text of one of its capabilities'
requirements changed, when a member's classification changed, or when the prompt changed. Everything else is
reproduced from `tools/feature-list/cache/`. A run with nothing to do invokes no model at all.

The **prompt digest** is a digest of the files under `tools/feature-list/prompts/`. Editing an instruction file
therefore invalidates every area's cached prose, which is the intended effect of a tone change and needs no
hand-bumped version number.

Cases: `regeneration: nothing changed means no dirty area`, `regeneration: an instruction change dirties every
area`, `delta: a prose-only edit does not dirty an area`.

## 8. The version is an input

- **Rule: the version is an input.** `gen-feature-list.sh --release <versionName>` takes the version; nothing
  inside it discovers the version.

The build's version-state file (`app/release-version.properties`) is **gitignored and machine-local**, so a
fresh checkout, CI and another workstation have none. Reading it would make the notes ungeneratable exactly where
they are most wanted. The version's format (`<yyyy>-<MM>-<dd>-<N>`) is also **not lexicographically ordered** once
`N >= 10` — `-1 < -10 < -2` as strings — so the baseline snapshot is selected by comparing the four components
numerically.

Cases: `version: a run without a version fails with a usage error`, `version: the version-state file is never
read`, `snapshot: versions order as the release format orders them (-1 < -10 < -2)`.

## 9. What a change owes when it touches this

- Introducing a capability: add its classification line (`specs.json`) in that same change. The gate reads an open
  change's delta specs, so the line is due before the archive rather than after it.
- Renaming a requirement: nothing — the run pairs the vanished key with its replacement and reports a change,
  not a removal. A rename that the pairing cannot match is reported for review rather than published.
- Changing a phrasing instruction: nothing — the prompt digest invalidates the affected prose. Check the
  regenerated areas before committing, since the run will invoke a model for every area.
- Adding a feature area: add it to `areas.json` with an order, then classify at least one spec into it; an area
  with no user-visible capability renders no heading, which is also how an internal area stays invisible.
- Publishing a capability in the catalogue: name its spec in a highlight in `highlights.json`. Nothing else puts it
  on the page, and a selling point that reaches no entry fails the run — so adding a highlight and adding the
  classification line for a new spec are the two steps a change owes when what it ships is worth telling a user
  about.
- A spec leaving the shipped set: nothing. Its highlight is reported as stale and no longer required, and its
  capabilities are not published as changes.
- Never edit `FEATURES.md`, `RELEASE-NOTES.md` or `STORE-LISTING.md` by hand.

## 10. Store images

The store set — the 512 px icon, the 1024x500 feature graphic and the screenshots of each Play slot — is the one part
of the listing that is a picture, and it is held to the same rule as the prose: nothing in it is hand-made.

- **Rule: a frame is a capture of a declared state.** `tools/store/capture-phone.sh <state>` and
  `tools/store/capture-auto.sh <state>` photograph one line of `tools/store/states-phone.txt` / `states-auto.txt`, from a
  fixed starting point, at the slot's own size. A frame that a script did not write is not part of the set.
- **Rule: the slot table is the only declaration.** A slot's directory, pixel size and minimum count live in
  `tools/store/slots.tsv` and nowhere else; the capture scripts and the check read that file, so a slot cannot be
  photographed at one size and accepted at another.
- **Rule: the manifest and the thumbnails are derived.** `store/manifest.json` (slot, size, SHA-256 per frame) and the
  400 px thumbnails under `docs/store/` are rebuilt by the capture after every shot. A hand edit of either is a
  contract that no longer matches the bytes.
- **Rule: the check refuses Play's rules, and the content is a person's judgement.** `tools/check-store-assets.sh`
  refuses a format, a size, an aspect outside 1:2–2:1, a count below the slot's floor, a manifest that disagrees with
  the tree, a missing or mis-sized thumbnail and a mis-sized brand image. What a frame *shows* is not a machine's
  verdict: it is stated once in the README's sentence for that state.
- **Rule: the two AAOS profiles are Google's, not this AVD's.** The AAOS slots are 800x1280 and 1024x768. The car AVD
  this repository drives is 1080x600, which is neither, so its frames are not AAOS slot frames at all.

Cases: `store#anUnknownSlotIsRefused`, `store#aSlotDirectoryTheTreeLacksIsRefused`,
`store#aFrameThatIsNotAJpegIsRefused`, `store#aFrameOfTheWrongSizeIsRefused`,
`store#aFrameWiderThanTwoToOneIsRefused`, `store#aFrameTallerThanOneToTwoIsRefused`,
`store#aFrameInsidePlaysBoundsPasses`, `store#aFrameTheManifestDoesNotNameIsRefused`,
`store#aManifestEntryWithNoFrameIsRefused`, `store#aFrameEditedAfterTheContractIsRefused`,
`store#aSlotBelowItsMinimumIsRefused`, `store#aSlotAtItsMinimumPasses`,
`store#aFrameWithoutAThumbnailIsRefused`, `store#aThumbnailOfAnotherWidthIsRefused`,
`store#anIconThatIsNot512IsRefused`, `store#aFeatureGraphicOfAnotherSizeIsRefused`,
`store#anUndeclaredStateNameIsRefused`, `store#noCaptureScriptClearsAppData`,
`store#theAaosSlotsAreTheTwoProfilesGoogleNames`.

## 11. The generation run is scheduled, and the release build is not its caller

The three documents go stale the moment a change archives a capability spec, so the run that keeps them current
belongs to a clock and not to a habit.

- **Rule: the documents are regenerated by a scheduled run, not by hand.**
  `.github/workflows/feature-list.yml` runs `tools/gen-feature-list.sh` on a cron and commits `FEATURES.md`,
  `RELEASE-NOTES.md` and `STORE-LISTING.md` when their bytes changed.
- **Rule: the phrasing seam is filled by one one-shot pi run per area.**
  The tool never calls a model: `tools/feature-list/phrase-pi.sh` reads the bundle the tool pipes to it, hands the
  bundle's own prompt file to `pi -p` and writes the prose to stdout. The model is `FEATURE_LIST_MODEL`, and the
  provider's key is read by `pi` from its own environment variable.
- **Rule: the version is an input to the run, and the run is given one.**
  A manual run names it in the dispatch input, the scheduled run reads the repository variable
  `FEATURE_LIST_VERSION`, and neither present is a red job rather than a guess (§8).
- **Rule: the release build stays model-free, and a red run writes nothing.**
  No Gradle file calls the tool, so a release never depends on a model; a run whose gates refuse it publishes
  nothing and leaves the committed documents the last good ones.
- **Rule: the shape of the run is checked in CI, and the check names the file and the line.**
  `tools/check-feature-list-schedule.sh` reads the workflow and the wrapper — the cron, the version input,
  `--release`, `--phrase-cmd`, the wrapper's `pi -p`, the absence of a swallowed failure, the absence of a read of
  the machine-local version file, the commit of the three documents and the model-free release build — and
  `tools/tests/check-feature-list-schedule-selftest.sh` is its suite.

Cases: `feature-list-schedule#theScheduledRunCarriesTheVersion`,
`feature-list-schedule#aMissingScheduleIsReported`,
`feature-list-schedule#aMissingVersionInputIsReported`,
`feature-list-schedule#aMissingVersionArgumentIsReported`,
`feature-list-schedule#aMissingPhraseSeamIsReported`,
`feature-list-schedule#aMissingPublishStepIsReported`,
`feature-list-schedule#aSwallowedFailureIsReported`,
`feature-list-schedule#aLocalVersionFileIsReported`,
`feature-list-schedule#aModelInTheReleaseBuildIsReported`.
