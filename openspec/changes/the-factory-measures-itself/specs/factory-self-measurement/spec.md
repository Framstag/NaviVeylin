## Purpose

Measures the machinery of an unattended software factory — whether a review was worth its cost, whether a proof
is mechanical, whether a red run is attributable and whether the person's queue needs them now — instead of
measuring only the tree the machinery acts on.

## ADDED Requirements

### Requirement: A case that flips on one commit is reported

The run SHALL read the gate logs the tree already keeps — the item's own record and every log of the same shape
named in the row's sources — keyed by the commit under test, and SHALL file every case that reports both red and
green on that one commit as one condition per case, so the identity of the condition is the case and never the
flip.

#### Scenario: A case that flips on one commit is reported

- **WHEN** one case reports red and green on the same commit under test
- **THEN** a row files the case and both verdicts within one weekly item, never one item per flip
- **Case**: `flake#aCaseThatFlipsOnOneTreeIsReported`

### Requirement: A diff's review obligation follows the paths it touches

The run SHALL classify the paths a diff touches through the declared tiers of `tools/review-tiers.tsv` — read through the path→rules map, never by the diff's size — and SHALL refuse a tier-1 path in a diff that was given no reviewer round, naming the path and its tier.

#### Scenario: A low-risk path set needs no reader

- **WHEN** a diff touches only tier-0 paths and no reviewer round was given
- **THEN** it passes, and the tier the diff was read at is recorded beside the review round
- **Case**: `review-tier#aLowRiskPathSetNeedsNoReader`

#### Scenario: A high-risk path without a reader is refused

- **WHEN** a diff touches a tier-1 path and no reviewer round was given
- **THEN** the check refuses it, naming the path and its tier
- **Case**: `review-tier#aHighRiskPathWithoutAReaderIsRefused`
