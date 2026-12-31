# Tasks — release-script

- [ ] 1.1 Write `tools/release.sh` with version computation (same rule as `app/build.gradle.kts`), `--dry-run`, `--sections <dir>` and the stop at a missing section.
- [ ] 1.2 Make the script emit bundles, assemble sections via `gen-feature-list.sh`, copy the three documents to the repository root, write `release-notes/<lang>/default.txt` from the `STORE-LISTING.md` section (stopping when a language file is missing) and run `./gradlew release :app:publishMobileReleaseListing :app:publishMobileReleaseBundle :app:publishAutomotiveReleaseBundle`.
- [ ] 1.3 Run `check-store-metadata.sh` before the Gradle invocation and assert the Gradle release line equals the computed version.
- [ ] 2.1 Add a shell self-test covering the three cases in `specs/release-script/spec.md` and register it in `tools/case-harnesses.json`.
