# Tasks

Reference: `proposal.md` for the condition and the surface, `design.md` for the cut's rules. `skip_specs: true`
(see `.openspec.yaml`) — the change edits no requirement; it satisfies `documentation-ownership` "The routing cost
is measured" by moving a section the document carried.

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh` and `bash tools/check-doc-values.sh` on the
repository, mapped for `*.md` by `tools/loop/loop.conf`'s `LOOP_GATE_SUITES`, plus the change's own probe.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with three cases — `docsize#thePhoneMapDocumentFitsItsBound`,
      `docsize#thePaletteSectionMovedToTheStylingDocument` and `docsize#theStylingDocumentFitsItsBound` (the
      counter-case) — and run it on the base content. Verify: `tests=3 failures=2`, the two failures named with
      their messages (33142 > 32000; section 8a in UIPhoneMap.md not MapStyling.md) and the counter-case green
      (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`).
      *(spec: documentation-ownership, "The routing cost is measured")*
- [x] 1.2 Record the row's own reading beside it: on the base content the sensor prints
      `UIPhoneMap.md bytes=33142 lines=426 (bound 32000 bytes)` and the violation verdict. Verify: the probe's
      33142 equals the row's measurement.
- [x] 1.3 Record the post-fix reading: `evidence/sensor-after-fix.log` carries the two documents' byte counts,
      both under bound (31273 and 24946).

## 2. Cut the section

- [x] 2.1 `guidelines/UIPhoneMap.md`: remove section 8a — its heading through the line before section 10a —
      and nothing else. Verify: the probe's `docsize#thePhoneMapDocumentFitsItsBound` passes (31273 ≤ 32000).
- [x] 2.2 `guidelines/MapStyling.md`: append section 8a before section 17, the document that owns the
      stylesheet/palette subject. Verify: the probe's `docsize#thePaletteSectionMovedToTheStylingDocument`
      passes and the document stays under bound (24946 ≤ 32000).
- [x] 2.3 `guidelines/UIPhoneMap.why.md` / `guidelines/MapStyling.why.md`: move the section-8a rationale with
      the section and point the section's own companion reference at `MapStyling.why.md`.
- [x] 2.4 `AGENTS.md`: move section 8a from the phone-map row to the stylesheet row, and its sub-section
      measurement with it. Verify: `bash tools/check-doc-routes.sh` reports no missing document and no
      unresolved reference.
- [x] 2.5 `tools/doc-routes.json`: name `MapStyling.md` for the section entry and its three rules, and move
      the three rules off the `guidelines/UI*.md` route onto the `guidelines/MapStyling.*` route. Verify:
      `bash tools/check-rule-routes.sh` reports every named rule reached and every document matched, and
      `bash tools/check-doc-routes.sh` resolves every rule reference.

## 3. Completion

- [x] 3.1 Run the probe again on the changed tree. Verify: `tests=3 failures=0` (`evidence/green-after-fix.xml`,
      `evidence/green-after-fix.log`), 31273 and 24946 bytes, section 8a only in `MapStyling.md`.
- [x] 3.2 Run the structural checks the gate's plan names for the delta and repair each refusal. Verify:
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-doc-values.sh` and
      `tools/check-openspec-hygiene.sh` all exit 0 (`evidence/struct-checks.log`).
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-phone-map-document-fits-its-bound --root .`
      and fix what it reports. Verify: exit 0 (`evidence/evidence-check.log`).
