# Design — the guard reads the entry, not the count

## Root cause

One mechanism. `tools/issues/create.sh` treats the `questions` array as a thing to be **counted**, in both of the
guards that stand between a tier-B finding and the tracker:

- the count (`(.questions // []) | length`, `tools/issues/create.sh:284` on the base commit) reports four strings
  as four questions, so `decision-missing` does not fire;
- the decision read (`[.questions[]? | select((.decision // "") == "") …]`, `tools/issues/create.sh:290` on the base
  commit) raises `jq: error … Cannot index string with string ("decision")` on a string entry and leaves the
  selection empty, so the second refusal at `tools/issues/create.sh:292` on the base commit does not fire.

The filing path then writes the item, prints `0 recorded decision(s)` and exits 0. Five items on 2026-12-16/17
(#1393, #1401, #1402, #1403, #1426) were filed that way.

## The single fix

Refuse the entry, then count the answered ones:

- a `question-shape` refusal, exit 3, naming every entry that is not an object, before either decision guard runs;
- the `decision-missing` guards read `select(type == "object")` first, so a string never reaches `.decision`;
- the count is of answered object entries, not of the array.

The refusal name is new because it is a different fact from a missing decision: the finding carries a value of the
wrong type, and `decision-missing` would send the filer to write an answer that is already in their head.

## Blast radius

- `tools/issues/create.sh`: the header's statement of the field, and the tier-B guard block only. The tier-A path,
  the label gate, the gate check and the body record are untouched.
- `tools/issues/tests/issue-tooling-cases.sh`: one case (list, dispatch, body). The two existing tier-B cases assert
  the same messages they asserted before, because the reordered guards keep both refusals' text.
- `.pi/skills/create-issue/SKILL.md` and `guidelines/Backlog.md` §5: prose only.
- `tools/doc-routes.json`: one rule entry on the existing `guidelines/Backlog.*` route, so the named rule the
  guidelines gain is reached by a glob (the `check-rule-routes.sh` invariant for every `**Rule: <name>**`).

No compiled file is touched, so the change owes no Gradle build; the owning gate is
`tools/issues/tests/issue-tooling-selftest.sh` plus the structural checks.

## Alternatives the evidence eliminated

1. **Filter only the decision read** (`select(type == "object")` in the second guard, count unchanged). A string array
   would then reach `decision-missing` — refused for the wrong reason, naming nothing, and telling the filer to write
   an answer rather than to write an object. Eliminated by the case's third assertion (the entry is named).
2. **Read `.decision?` so a string yields empty** and keep the length count. The length count is precisely what
   reports four strings as four questions; with `?` the second guard goes quiet too, and nothing is refused at all.
3. **A schema check over the whole payload.** The payload has no schema anywhere else in this engine, and a second
   validation vocabulary in one writer is a rule with two homes. The array's own entries are the only thing this
   change is about.

## Rollback

Revert the five files listed above and the spec delta in `openspec/specs/backlog-source-of-truth/spec.md`.
No data, no migration, no archive state.

## Open decisions

none
