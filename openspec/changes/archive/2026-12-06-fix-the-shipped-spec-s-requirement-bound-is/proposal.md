# The shipped spec's requirement bound is read by nothing

## Why

`AGENTS.md` states the bound — "a requirement's body stays at most 500 characters — the body, not its
scenarios … the limit is read on an `ADDED` block before it lands … and on the shipped spec after archive,
a `MODIFIED` block exempt because its text is the existing requirement kept whole" (AGENTS.md:241-246). Until
this change nothing read that second half: the sentence named no reader.

**Root cause.** The only place CI opens the shipped corpus is `tools/check-openspec-hygiene.sh:178`, and that
pass asks one question: is a `## Purpose` still the archive placeholder? The bound is read on an `ADDED` block
by the OpenSpec validator alone (`Requirement text is very long (>500 characters)`, a WARNING), and a
`MODIFIED` block is exempt while it is a delta — so a `MODIFIED` block archives into shipped text that no pass
measures. Each archive of a change that modified a requirement can lengthen that text past the bound in
silence, and nothing counts the corpus.

**Measured on the base of this change** (2026-12-06):

- `openspec validate --specs --strict` — `Totals: 98 passed, 95 failed (193 items)`, and every one of the
  messages behind those failures is the same warning: 290 `Requirement text is very long (>500 characters)`
  occurrences, no `[ERROR]` of any other kind. The whole of the red is one bound.
- `grep -n 'validate --specs' .github/workflows/*.yml` — no match. No workflow reads the shipped corpus this
  way, so the sentence is obeyed by whoever remembers it.

The commodity is not one spec's habit: red specimens include `openspec/specs/backlog-sensors`,
`openspec/specs/about-dialog` and `openspec/specs/agent-issue-loop`.

**The two counts, and why they differ by one.** The validator reports 290; the pass counts 289 bodies over the
bound. The one difference is a requirement in the last position of its file, whose trailing scenarios the
validator reads into the requirement's own text — `AGENTS.md` bounds the body and not its scenarios, so the pass
stops at the next heading of any level and does not count them.

**Not the fix.** Shortening the 289 texts. Each trim is a judgement about which sentence is an example or an
edge case that belongs in a scenario, so no single edit settles it, and the corpus would regrow the moment the
next `MODIFIED` block archives without a bound reading it.

**The fix.** One pass added to `tools/check-openspec-hygiene.sh` — every requirement body of every shipped
`spec.md` under `openspec/specs/`, nested capabilities (`auto/*`, `share/*`) included, held against the
500-character bound, with the 289 the pass measures today as a ratchet baseline it counts down from and never up
(`architecture/openspec-requirement-bound.baseline`). A requirement at or under the bound passes; a count above
the baseline is a `::error::` naming the file and the requirement's index; the count and the baseline are
printed on every run so a shrink is visible. This is the shape `guidelines/Structure.md` §4 gives the structure
ratchet — a machine-readable count that only decreases — and it asks nothing of the 289 texts.

## Route

LOOP-ROUTE: guidelines/Structure.md §4

## What changes

- `tools/check-openspec-hygiene.sh` gains class 7 and the baseline it reads.
- `architecture/openspec-requirement-bound.baseline` records the count measured on this base.
- `tools/tests/check-openspec-hygiene-selftest.sh` gains
  `artifact-hygiene#theShippedSpecRequirementBoundIsRead`, the red half of the pass.
- `AGENTS.md` names the pass beside the sentence that states the bound.
- `guidelines/Structure.md` §4 names the second instance of the ratchet shape.

## Surface

`surface: 1 case added, 0 rewritten, 2 fixture helpers added — tools/look.sh 'check-openspec-hygiene'`
