# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the cut's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "The routing
cost is measured" by moving a section the document carried.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh` and `bash tools/check-doc-values.sh` on the
repository, mapped for `*.md` by `tools/loop/loop.conf`'s `LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `docsize#theEvidenceDocumentFitsItsBound`,
      `docsize#theSectionMovedToTheNativeDocument` and `docsize#theNativeDocumentFitsItsBound` (the counter-case)
      — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with their
      messages (34306 > 32000; section 11 in BuildEvidence.md not BuildNative.md) and the counter-case green
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "The routing cost is measured")*
- [x] 1.2 Record the row's own reading beside it:
      `SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh`
      prints `BuildEvidence.md bytes=34306 lines=402 (bound 32000 bytes)` and the violation verdict. Verify: the
      probe's 34306 equals the row's measurement (`evidence/sensor-on-HEAD.log`).

## 2. Cut the section

- [x] 2.1 `guidelines/BuildEvidence.md`: remove section 11 "Measuring a phone UI finding (do this before
      changing code)" — its heading through the end of the file — and trim the title and the intro of the
      subject it no longer carries; nothing else changes. Verify: the probe's
      `docsize#theEvidenceDocumentFitsItsBound` passes (31341 ≤ 32000).
- [x] 2.2 `guidelines/BuildNative.md`: append the section between §10k and section 12, its body unchanged except
      that its trailing companion pointer names `guidelines/BuildNative.why.md`. Verify: the probe's
      `docsize#theSectionMovedToTheNativeDocument` and `docsize#theNativeDocumentFitsItsBound` pass
      (18523 ≤ 32000).
- [x] 2.3 Move the rationale with its rules: remove the section-11 block from `guidelines/BuildEvidence.why.md`
      and append it to `guidelines/BuildNative.why.md` as an anchored section. Verify: `bash
      tools/check-doc-routes.sh` reports no anchor error for either companion — every `## §N` a companion
      writes names a section its base document carries.
- [x] 2.4 `guidelines/Build.md`: retarget the section-11 stub from `BuildEvidence.md` to `BuildNative.md`.
      Verify: the stub is the only change to that file and `tools/check-doc-routes.sh` resolves the reference.
- [x] 2.5 `AGENTS.md`: drop section 11 from the verdicts row and the row's label, and fold the on-device
      row's trailing section-11 pointer into its `BuildNative.md` list. Verify: `tools/check-doc-routes.sh`
      reports no missing document and no unresolved reference.
- [x] 2.6 `tools/doc-routes.json`: move the section-11 entry and its five rule references from the
      `guidelines/BuildEvidence.*` route to the `guidelines/BuildNative.*` route. Verify:
      `bash tools/check-rule-routes.sh` reports every named rule reached and every document matched, and
      `bash tools/check-doc-routes.sh` resolves every rule reference.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0` (`evidence/green-after-fix.xml`,
      `evidence/green-after-fix.log`), 31341 and 18523 bytes, section 11 only in `BuildNative.md`.
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh`,
      `tools/check-openspec-hygiene.sh` and `tools/check-todo-references.sh` all exit 0
      (`evidence/struct-checks.log`).
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-evidence-document-fits-its-bound --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
