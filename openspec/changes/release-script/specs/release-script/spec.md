## ADDED Requirements

### Requirement: One command drives a release from features to Play upload

`tools/release.sh` SHALL compute the next release version from `app/release-version.properties` with the same rule as `app/build.gradle.kts`, run the feature-list generator for that version, prepare the release-note files, and run the single Gradle invocation `release` with the three publish tasks.

#### Scenario: theNextVersionFollowsTheStateFileRule

- **WHEN** the script computes the next version on the same day as `lastDate`
- **THEN** the running number is incremented and the version code is incremented by one
- **Case**: `release-script#theNextVersionFollowsTheStateFileRule`

#### Scenario: aMissingSectionStopsBeforeUpload

- **WHEN** `gen-feature-list.sh` writes bundles and section files are missing
- **THEN** the script exits non-zero without writing release notes or calling Gradle
- **Case**: `release-script#aMissingSectionStopsBeforeUpload`

#### Scenario: releaseAndPublishRunInOneInvocation

- **WHEN** all sections and release-note files are present
- **THEN** one Gradle invocation carries `release` and the three publish tasks, and the printed version equals the computed one
- **Case**: `release-script#releaseAndPublishRunInOneInvocation`
