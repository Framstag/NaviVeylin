# Proposal — release-script

## Why

A NaviVeylin release is today a hand-joined sequence across two tool families: the feature-list generator
(`bash tools/gen-feature-list.sh`, model-phrased sections, snapshot and cache writes, copying three generated
documents to the repository root) and Gradle Play Publisher (`./gradlew release` plus three publish tasks in
one invocation so the version is bumped once and not the fallback). Each step has a rule that is easy to
forget — the next version must be predicted before the generator runs, the store-listing section must be
copied and translated into `app/src/main/play/release-notes/<lang>/default.txt` before the publish tasks run,
and `release` must sit in the same Gradle invocation as the publish tasks or the fallback version (code 19)
is uploaded and Play rejects it.

The release 2026-12-31-1 was driven by hand in exactly this order; every step worked, and every step was a
detail a person had to remember.

## What changes

- **One entry point** `tools/release.sh` that computes the next version from `app/release-version.properties`
  with the same rule as `app/build.gradle.kts` (same day +1, new day 1, code+1), runs the feature-list
  stages (`--emit-bundles`, section assembly, snapshot/cache/document copy), writes the release-note files from
  the generated `STORE-LISTING.md` section (English verbatim, German translated), and ends in the single
  Gradle invocation `release :app:publishMobileReleaseListing :app:publishMobileReleaseBundle
  :app:publishAutomotiveReleaseBundle`.
- **An explicit stop** for the model-phrased sections: the script emits the bundles and halts (exit code)
  when sections are missing, so an unattended caller never assembles a release with stale prose; a
  `--sections <dir>` argument continues from prepared sections.
- **A `--dry-run`** that prints the version, dirty areas and the exact commands without writing or uploading.

surface: the release procedure — `bash tools/release.sh --dry-run`

## Out of scope

- The GitHub Actions workflow and its credentials (a separate decision).
- AAOS screenshots (`tools/store/publish-automotive-screenshots.sh`) — run when the frames change, not per
  release.
