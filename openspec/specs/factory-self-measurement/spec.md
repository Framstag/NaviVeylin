# factory-self-measurement Specification

## Purpose

Measures the machinery of an unattended software factory — whether a review was worth its cost, whether a proof
is mechanical, whether a red run is attributable and whether the person's queue needs them now — instead of
measuring only the tree the machinery acts on.

## Requirements

### Requirement: A case that flips on one commit is reported

The run SHALL read the gate logs the tree already keeps — the item's own record and every log of the same shape
named in the row's sources — keyed by the commit under test, and SHALL file every case that reports both red and
green on that one commit as one condition per case, so the identity of the condition is the case and never the
flip.

#### Scenario: A case that flips on one commit is reported

- **WHEN** one case reports red and green on the same commit under test
- **THEN** a row files the case and both verdicts within one weekly item, never one item per flip
- **Case**: `flake#aCaseThatFlipsOnOneTreeIsReported`
