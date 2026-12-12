# store-assets Specification

## Purpose

The project publishes a store set — the app icon, the feature graphic and the screenshots Google Play carries for each
of its device slots — captured from the app's own screens through a resumable per-state recipe, committed with a
machine-readable manifest, and refused by a check whenever a frame is not the format, the size or the count its slot
requires.

## ADDED Requirements

### Requirement: A slot is declared once, in the slot table

Every store slot — its directory, its pixel size, its minimum frame count and the profile it is captured from — SHALL
be declared in exactly one row of `tools/store/slots.tsv`. The capture scripts and the check SHALL read that file and
SHALL NOT carry a size of their own, so a slot cannot be photographed at one size and accepted at another without one
row changing.

#### Scenario: a directory the table does not name

- **WHEN** `store/manifest.json` carries a frame whose directory no row of the slot table names
- **THEN** the check refuses it, naming the frame and the directory, and counts it as a manifest refusal
- **Case**: `store#anUnknownSlotIsRefused`

#### Scenario: a declared slot with no directory

- **WHEN** a slot row names a directory the tree does not hold
- **THEN** the check refuses the slot by name rather than reporting an empty set as accepted
- **Case**: `store#aSlotDirectoryTheTreeLacksIsRefused`

### Requirement: Every frame is a JPEG at its slot's size

A committed frame SHALL be a JPEG whose pixel size equals its slot's width and height exactly. A file of another format
in a slot directory SHALL be refused, not ignored, and a frame of another size SHALL be refused whatever its aspect
ratio.

#### Scenario: a frame of another format

- **WHEN** a slot directory holds a `.png` beside its frames
- **THEN** the check refuses it as a frame that is not a JPEG file
- **Case**: `store#aFrameThatIsNotAJpegIsRefused`

#### Scenario: a frame of another size

- **WHEN** a phone frame is 1080x2400 while the slot declares 1080x1920
- **THEN** the check refuses it, naming both sizes
- **Case**: `store#aFrameOfTheWrongSizeIsRefused`

### Requirement: The frame obeys Play's own bounds

A committed frame SHALL lie within the bounds Google Play publishes for a screenshot: at least 320 px and at most 3840
px on either edge, and an aspect ratio no wider than 2:1 and no taller than 1:2. The 1080x2400 display of the phone AVD
this project drives is 2.22:1 and SHALL be refused, so a capture that photographs the AVD's own size cannot be
published.

#### Scenario: a frame wider than the ceiling

- **WHEN** a slot holding a 1600x700 frame is checked
- **THEN** the frame is refused as too wide
- **Case**: `store#aFrameWiderThanTwoToOneIsRefused`

#### Scenario: a frame taller than the floor

- **WHEN** a slot holding a 700x1600 frame is checked
- **THEN** the frame is refused as too tall
- **Case**: `store#aFrameTallerThanOneToTwoIsRefused`

#### Scenario: a frame inside the bounds

- **WHEN** every frame is inside the size and aspect bounds and carries its slot's count
- **THEN** the check reports `STORE-ASSETS: ok` and the set is publishable
- **Case**: `store#aFrameInsidePlaysBoundsPasses`

### Requirement: The manifest and the tree agree in both directions

`store/manifest.json` SHALL be derived from the committed frames and SHALL name every one of them with its slot, its
size and its SHA-256. A frame the manifest does not name, an entry whose file is absent, and a frame whose bytes no
longer match its recorded digest SHALL each be refused.

#### Scenario: an unmanifested frame

- **WHEN** a frame sits in a slot directory and the manifest does not name it
- **THEN** the check refuses it as a frame not in the manifest
- **Case**: `store#aFrameTheManifestDoesNotNameIsRefused`

#### Scenario: an entry whose frame is gone

- **WHEN** the manifest names a frame the tree no longer holds
- **THEN** the check refuses the entry
- **Case**: `store#aManifestEntryWithNoFrameIsRefused`

#### Scenario: a frame edited after the contract

- **WHEN** a committed frame is replaced by different bytes of the same size
- **THEN** the check refuses it on the digest, because the contract was not rebuilt
- **Case**: `store#aFrameEditedAfterTheContractIsRefused`

### Requirement: A slot carries the count its listing needs

A slot SHALL carry at least the minimum number of frames the slot table declares for it — Google's own floor for the
slot, so an AAOS listing carries its portrait and its landscape frames rather than one of them.

#### Scenario: a slot below its minimum

- **WHEN** the AAOS portrait slot holds one frame while the table declares two
- **THEN** the check refuses the slot, naming the count it holds and the count it needs
- **Case**: `store#aSlotBelowItsMinimumIsRefused`

#### Scenario: a slot at its minimum

- **WHEN** every slot holds exactly its declared minimum
- **THEN** no count refusal is reported
- **Case**: `store#aSlotAtItsMinimumPasses`

### Requirement: One 400 px thumbnail per frame

Every committed frame SHALL have a thumbnail under `docs/store/`, named for its slot and its state, exactly 400 px wide.
A missing thumbnail and a thumbnail of another width SHALL both be refused, because the README and the store set are the
only two copies and a stale thumbnail is a picture of a frame nobody ships.

#### Scenario: a frame with no thumbnail

- **WHEN** a frame's thumbnail is absent from `docs/store/`
- **THEN** the check refuses it, naming the thumbnail path
- **Case**: `store#aFrameWithoutAThumbnailIsRefused`

#### Scenario: a thumbnail of another width

- **WHEN** a thumbnail is 800 px wide
- **THEN** the check refuses it, naming its width
- **Case**: `store#aThumbnailOfAnotherWidthIsRefused`

### Requirement: The brand images are composed from the shipped artwork

The store SHALL carry `store/icon-512.png` at 512x512 and `store/feature-graphic.png` at 1024x500. Both SHALL be
composed by `tools/store/make-brand.sh` from the adaptive icon's own background colour and foreground path, so the store
icon cannot drift from the icon the app installs, and neither SHALL carry prose the listing gate has not published.

#### Scenario: an icon that is not 512

- **WHEN** the icon is 192x192
- **THEN** the check refuses it, naming the size Play holds
- **Case**: `store#anIconThatIsNot512IsRefused`

#### Scenario: a feature graphic of another size

- **WHEN** the feature graphic is 1023 px tall
- **THEN** the check refuses it
- **Case**: `store#aFeatureGraphicOfAnotherSizeIsRefused`

### Requirement: A capture costs one state and re-provisions nothing

A capture SHALL photograph one named state per invocation, SHALL refuse a state name it does not declare before it
touches a device, and SHALL NOT uninstall the app, clear its data or wipe the device: the map databases an AVD carries
are the slowest thing in the recipe to get back.

#### Scenario: an undeclared state name

- **WHEN** `capture-phone.sh 99-invented` runs
- **THEN** it exits with a usage refusal naming the state and the declared ones, and no device is contacted
- **Case**: `store#anUndeclaredStateNameIsRefused`

#### Scenario: no script clears the app's data

- **WHEN** the capture scripts are read for destructive package commands
- **THEN** no script carries an uninstall, a package clear or a device wipe
- **Case**: `store#noCaptureScriptClearsAppData`

### Requirement: The car frames are the two profiles Google names

The AAOS slots SHALL be 800x1280 portrait and 1024x768 landscape. This repository's own car AVD is 1080x600 and SHALL
NOT be a slot, because Play accepts an AAOS screenshot only at a profile it names.

#### Scenario: the AAOS slot table

- **WHEN** the slot table's `aaos-` rows are read
- **THEN** they declare 800x1280 and 1024x768, and no other size
- **Case**: `store#theAaosSlotsAreTheTwoProfilesGoogleNames`
