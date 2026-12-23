# release-dex-requirement Specification

## Purpose

TBD - created by archiving change play-product-requirements. Update Purpose after archive.

## Requirements

### Requirement: Release bundles refuse DEX above the Play threshold

The release target SHALL measure the total packaged `*.dex` bytes inside each release Android App
Bundle — mobile and automotive separately — and SHALL fail the release when either total exceeds
10,000,000 bytes. The check SHALL report the measured byte count per flavor and SHALL treat a
bundle with no DEX entry as an error.

#### Scenario: DEX over the threshold fails the release
- **WHEN** a release bundle carries more than 10,000,000 bytes of packaged DEX
- **THEN** the release fails naming the flavor, the measured bytes and the 10 MB threshold
- **Case**: DexSizeGateTest#overThresholdIsRefused

#### Scenario: Each flavor is measured separately
- **WHEN** the mobile and automotive bundles carry different DEX totals
- **THEN** each flavor is compared with the threshold on its own total
- **Case**: DexSizeGateTest#eachFlavorIsMeasuredSeparately

#### Scenario: DEX under the threshold passes with its byte count
- **WHEN** a release bundle carries 10,000,000 bytes of DEX or less
- **THEN** the check passes and records the measured byte count
- **Case**: DexSizeGateTest#underThresholdPassesWithByteCount

#### Scenario: A bundle with no DEX is an error
- **WHEN** a bundle contains no `*.dex` entry
- **THEN** the check reports an error instead of passing
- **Case**: DexSizeGateTest#bundleWithoutDexIsAnError
