# Tasks — only allowlisted comments influence the tooling

## 1. The filter and its readers

- [x] 1.1 `tools/issues/lib.sh` — add `issues_allowed_authors_json` and `issues_filter_comments`, filtering comments by
      the profile's `allowedAuthors`, and use the filter before `issues_derive_park` reads the last comment.
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --case 'answer#deriveParksTheRecordedWait'`.
- [x] 1.2 `tools/issues/answer.sh`, `decisions.sh`, `shaping.sh`, `duplicates.sh`, `resolve-stale.sh` — filter each
      issue or issue list before consuming `.comments`.
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --case 'decisions#anUnlistedCommentIsIgnored'` and
      `bash tools/issues/tests/resolve-stale-selftest.sh --case 'resolver#anUnlistedParkingMarkerIsIgnored'`.
- [x] 1.3 `tools/loop/lib.sh` — filter `loop_issue_json --comments` and the rolling-state comment-id fallback;
      `tools/loop/run.sh` reads its auto-answer sheet through the same filtered read.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prompt#anUnlistedAuthorsCommentNeverReachesThePackage'`.
- [x] 1.4 `tools/issues/core/WorkPackage.java` — filter comments by the profile's allowlist before rendering the
      decision block, so unlisted text never reaches a child's package or prompt.
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --case 'WorkPackage#unlistedCommentIsNotReadAsADecision'`.
- [x] 1.5 `tools/sensors/lib.sh` — filter the row's issues' comments before marker reads.
      Verify: `bash tools/sensors/tests/sensor-selftest.sh --case 'report#anUnlistedCommentIsIgnored'`.

## 2. Cases, fixtures and checks

- [x] 2.1 Update the issue-tooling fixtures whose comments carry an author, and add the unlisted-comment cases for
      WorkPackage, decisions, shaping, duplicates, answer, resolve-stale, pre-screen, prompt/package and sensors.
- [x] 2.2 `tools/loop/layout.tsv` and `tools/loop/shared.tsv` — raise the changed engine bounds with their reasons and
      declare `run.sh` as a reader of `loop_issue_json`.
      Verify: `bash tools/gen-layout-table.sh --root . --check` and
      `bash tools/loop/tests/loop-selftest.sh --case 'driver#theSharedNamesAreDeclared'`.
