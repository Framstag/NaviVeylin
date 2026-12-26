# Tasks — #1702, the normative car document carries no issue reference

LOOP-ROUTE: guidelines/UICar.md §3a

No spec delta (`skip_specs: true`, see `.openspec.yaml`): `documentation-ownership`' "A normative document carries no
rationale and no procedure" already forbids an `issue #N` reference, and this change removes one. No compiled file
is touched, so no task owes a build; the `normative-purity` row and the probe below are the verification.

## 1. The red on the base

- [x] 1.1 `guidelines/UICar.md:126` carries `(issue #995)` on the base `31f3d0a7`. Verification:
      `git show HEAD:guidelines/UICar.md | grep -nE 'issue #[0-9]'` prints one line, and the row's own scan is
      `126\tissue` (`evidence/sensor-on-HEAD.txt`).
- [x] 1.2 The red case fails on HEAD. Verification: `evidence/red-on-HEAD.log` prints
      `FAIL  docpurity#theUICarDocumentCarriesNoIssueReference — UICar.md carries 1 issue reference(s)`, carried by
      `evidence/red-on-HEAD.xml` (`tests=3 failures=1`, 2026-12-26).

## 2. The single-line removal

- [x] 2.1 Delete ` (issue #995)` from `guidelines/UICar.md:126`, leaving the rule's sentence otherwise byte for byte.
      Verification: `git diff -- guidelines/UICar.md` shows one changed line and no other hunk.

## 3. The green

- [x] 3.1 The probe passes on the tree this change leaves. Verification: `evidence/green-probe.log` prints
      `PASS  docpurity#theUICarDocumentCarriesNoIssueReference`, carried by `evidence/green-probe.xml`
      (`tests=3 failures=0`, 2026-12-26).
- [x] 3.2 The `normative-purity` row reports no `UICar` condition. Verification:
      `SENSORS_ROOT="$PWD" SENSORS_ROW='{"scope":"normative-purity"}' SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]'
      SENSORS_PROFILE="$PWD/tools/tooling.json" bash tools/sensors/metrics/doc-context.sh` prints no line with
      `"document":"UICar"` (`evidence/sensor-normative-purity-after.txt`).
- [x] 3.3 The change's mechanical pointer check is clean. Verification:
      `bash tools/loop/evidence-check.sh openspec/changes/fix-uicar-carries-no-issue-reference --root .`.
