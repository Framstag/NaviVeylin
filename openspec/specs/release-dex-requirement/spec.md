# release-dex-requirement Specification

## Purpose

The release build must satisfy Google Play's code-size requirement: an application whose DEX exceeds the documented threshold has to reach the coverage the policy asks for across optimisation, shrinking and obfuscation, and this capability states what the release target measures and what a build must report to prove it.

<!-- purpose-written: 2026-12-23 -->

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
