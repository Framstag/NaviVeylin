# Proposal — a plain-string `questions` array is refused, not counted

LOOP-ROUTE: guidelines/Backlog.md §5

## Why

**Root cause.** `tools/issues/create.sh` guards the tier-B shape twice, and both guards read the *count* of the
`questions` array rather than the *shape* of its entries. On the base commit
(`79efe07befab6c263530788d8c5c5c748fdef86f`) the first guard counts `.questions // [] | length`
(`tools/issues/create.sh:284` as it stands on that base; now `:289` for the shape guard, `:296` for the object-aware
read and `:301` for the answered count), a string entry counts as a question so `decision-missing` never fires, and
the second selects `.decision` from each entry (`tools/issues/create.sh:290` on the base) — a jq error on a string,
leaving `missing` empty so the second refusal at `tools/issues/create.sh:292` on the base does not fire either. The
filing then exits 0 having created an item with **0 recorded decisions**.

**Evidence, verified against the tree (issue #1427).** `tools/look.sh 'decision-missing|question-shape'` on the base
prints 10 matches in 7 files, of which the rule's *text* is in two: `tools/issues/create.sh` and
`tools/issues/tests/issue-tooling-cases.sh`; the rest are the spec, an archived change and this one.
`tools/issues/create.sh:284` and `:290` hold the two guards on the base.

**The red test.** `evidence/question-shape-probe.sh --engine base` restores `create.sh` from the base commit into a
copy of the tree and runs the new case against it:

```
PASS/FAIL create#aTierBWithStringQuestionsIsRefused
jq: error (at <stdin>:14): Cannot index string with string ("decision")
jq: error (at <stdin>:14): Cannot index string with string ("question")
filed as tier b — the change 'ready-change', 0 recorded decision(s): expected '3', got '0'
FAIL create#aTierBWithStringQuestionsIsRefused
PROBE engine=base tests=1 failures=1 timestamp=2026-12-18T12:36:28Z
```

`evidence/red-on-HEAD.xml`: `tests=1 failures=1` (`2026-12-18T12:36:28Z`). With the fix in the tree the same case is
`tests=1 failures=0` (`2026-12-18T12:36:29Z`, `evidence/after-change.xml`), and the structural checks named below
are green on the tree.

**The requirement it contradicts.** `openspec/specs/backlog-source-of-truth/spec.md:224`, "A tier-B finding names a
change that is ready, and its forks are answered on the item": the answered forks are what the worker's package
carries, and an item filed with `0 recorded decision(s)` carries none of them.

**Guideline section.** `guidelines/Backlog.md` §5 "Who may write what" — its park rule already states that a tier-B
filing records its answered forks in the answer's shape; a bare string in `questions` is that rule defeated by the
shape of the value instead of its absence.

## What changes

1. `tools/issues/create.sh` — an entry of `questions` that is not an object is refused by name (`question-shape`,
   exit 3, naming the entries), and the `decision-missing` count is over **answered object entries**. The header's
   own statement of the field gains the shape.
2. `tools/issues/tests/issue-tooling-cases.sh` — one case, `create#aTierBWithStringQuestionsIsRefused`, registered in
   the list and the dispatch, asserting exit 3, the refusal name, the named entry, and that no issue was filed.
3. `.pi/skills/create-issue/SKILL.md` — the tier-B bullet states the entry's shape, so the filer who reads the skill
   meets it before the tooling.
4. `guidelines/Backlog.md` §5 — one rule stating both halves (object entries, and a count of answered objects), with
   the 2026-12-16/17 filings that were lost and the case that guards it.
5. `tools/doc-routes.json` — the new §5 rule is added to the `rules` list of the `guidelines/Backlog.*` entry, so
   `tools/check-rule-routes.sh` reaches every named rule in `guidelines/Backlog.md`.

## Surface

surface: 1 case added, 0 rewritten, 0 fixtures realigned, 1 route entry added — the command
`tools/look.sh 'decision-missing|question-shape'` printed `LOOK: 10 matches in 7 files` on the base, of which 2 hold
the rule's text (`tools/issues/create.sh`, `tools/issues/tests/issue-tooling-cases.sh`); the new §5 rule adds one
entry to `tools/doc-routes.json`'s `guidelines/Backlog.*` route.

## Impact

Additive and non-breaking: a valid tier-B finding (`[{question, decision}]`) is filed exactly as before; only an
entry that is not an object is refused, and it was recording no answer. Rollback is the files this change touches
reverted — `tools/issues/create.sh`, the case, the skill, the guideline rule, the route entry and the spec delta —
with the change's `evidence/` and the case going with them.
