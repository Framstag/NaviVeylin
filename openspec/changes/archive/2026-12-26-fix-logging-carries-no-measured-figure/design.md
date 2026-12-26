# Remove the measured figure out of `guidelines/Logging.md` §2

## Root cause

`guidelines/Logging.md` §2 states the stylesheet-load rule with the dated evidence that shaped it — a
`(measured 2026-11-13 on `emulator-5554` …)` figure at `guidelines/Logging.md:52` and a dated load tally at
`:58`. The requirement `documentation-ownership` "A normative document carries no rationale and no procedure"
puts the rule and its refusal path in `<Concern>.md` and the measurement in `<Concern>.recipes.md`; a
`(measured YYYY-…)` figure and a timestamp are provenance, so the rule's body carries text the normative layer
must not hold.

## Single fix

Remove the two measured phrases from `guidelines/Logging.md` §2 and keep every rule clause. The companion
`guidelines/Logging.recipes.md` §2 already states the figure (`196 over 8 files`, the example line
`include/amenity.oss: 103 …`, `Measured 2026-11-13 on emulator-5554`) and the load count
(`5 loads measured 2026-11-13`), so no new text is required there. No rule statement, rule name or section
number changes; the base document keeps its own trailing pointer to the companion.

## Blast radius

Documentation only — `guidelines/Logging.md`. No compiled file is touched, so no Gradle task exists for the
delta and the structural checks stand in (`tools/check-doc-routes.sh`, `tools/check-openspec-hygiene.sh`).

## Rollback

`git revert` of the one commit restores the two measured phrases.

## Alternatives eliminated

- **Move the whole rule paragraph into the companion.** Rejected: the paragraph's rule statement and its refusal
  path — "one line per parsed style file", "never one line per rule occurrence", the re-download remedy — are
  what the normative document must carry, and the requirement's declared check judges no prose.
- **Delete the figure without the companion keeping it.** Rejected: the requirement's scenario closes the
  condition *because* the figure is stated in the companion, and `guidelines/Logging.recipes.md` §2 is where a
  reader re-running the measurement goes.
- **Turn the `normative-purity` row off.** Rejected: the row is the requirement's declared check, and disabling
  it would let rationale re-enter the layer it left.
