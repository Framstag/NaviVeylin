# Feature List — why

The rationale behind the rules in `guidelines/FeatureList.md`. Read beside the section it anchors to.

## §4 The classification is the only human judgement, and an unclassified spec stops the run

The split between the two states is report-only: nothing the run writes downstream reads it, so the only thing holding
it is the suite's assertions on the two figures. Those assertions do notice a changed expression — a mutation of
either `comm` set or of either count reds them (measured 2026-11-20, `tools/tests/gen-feature-list-mutations.json`
run against the base suite: five of five records red) — but an assertion is edited together with the expression
beside it, which is how the split itself landed. `tools/tests/gen-feature-list-mutations.json` is the versioned form
that outlives such a pair edit: one record per expression, each naming the case it reds, run by
`bash tools/mutate.sh --mutations tools/tests/gen-feature-list-mutations.json` (`.pi/skills/mutation-runner`), and
`tools/loop/loop.conf` names it against the classifier's path so the gate lists it. The suite's own `mutation:` case
pins that every record still quotes exactly one line of the tool, so a record a moved expression orphaned fails the
gate instead of waiting for a run nobody owes.
