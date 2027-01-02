# Tasks — a platform type yields the destination term

Reference: `proposal.md` for the evidence and the probe, `design.md` for the single fix and the alternatives the
evidence eliminated, `guidelines/Glossary.md` §4 for the rule the defect contradicts. No requirement is added, so
this change carries no `specs/` delta and no case.

## 1. The red probe

- [x] 1.1 `evidence/destination-term-probe.sh` — runs `tools/check-glossary.sh` over the tree and requires no
      `misplaced-term` finding for `destination#entity`; writes one JUnit-shaped tally and its own timestamp.
      Verify: on the base `7b302adc4f3bf376a2e573af7fa01bd0f4a41a63` it is `tests=1 failures=1`
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).

## 2. The rename

- [x] 2.1 `core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt` — rename the nested variant
      `DeepLinkResult.Destination` to `DeepLinkResult.Place`: the declaration, the KDoc link and every reference.
- [x] 2.2 The call sites and tests — `app/src/main/java/com/naviveylin/platform/share/SharedLocationParser.kt`,
      `auto/src/main/java/com/naviveylin/auto/host/DeepLinkAction.kt`,
      `auto/src/main/java/com/naviveylin/auto/navigation/NavigationSessionSeams.kt`,
      `auto/src/test/java/com/naviveylin/auto/host/DeepLinkDecisionTest.kt`,
      `auto/src/test/java/com/naviveylin/auto/host/DeepLinkReadTest.kt` and
      `auto/src/test/java/com/naviveylin/auto/navigation/DeepLinkLogMessageTest.kt`.
      Verify: `bash evidence/destination-term-probe.sh` → `tests=1 failures=0` (`evidence/after-change.xml`,
      `evidence/after-change.log`); the focused unit tests pass (`evidence/focused-tests.log`,
      `BUILD SUCCESSFUL`).

## 3. The structural checks this delta owes

- [x] 3.1 `bash -n evidence/destination-term-probe.sh`, `tools/check-doc-routes.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/tests/check-openspec-hygiene-selftest.sh` and
      `tools/gen-feature-list.sh --check-classification` — each exit `0` (`evidence/structural-checks.log`).

## 4. Verification

- [x] 4.1 The probe green on the change (`evidence/after-change.xml`); every tally copied into the item's evidence
      directory as it is produced.
- [x] 4.2 `bash tools/loop/measure.sh --change fix-a-platform-type-yields-the-destination-term` — the block, its
      pathspec and the checks it owes (`evidence/measure.log`).
- [x] 4.3 The gate is this worker's own: the change is archived before it and the gate is quoted, not improved.
