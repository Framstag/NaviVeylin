# Design — the rank rule answers the sheet it clears

## D1. One home for the numbers: the profile

`tools/tooling.json` gains `decisionScores.autoAnswer` — `winner`, `delta`, `runnerUpFloor`, `outcomes`
(`tools/tooling.json:102`). The checker reads it (`tools/issues/decision-sheet-check.sh:80`); both decision skills cite
the key and never the integer (`.pi/skills/answer-decision/SKILL.md:278`). A threshold written in a skill and in a
checker is two homes, and the repo's one-home rule is what stops a number that is edited in one place from lying in the
other. The section is optional: a project that carries none, or a value left empty, declares that no sheet is answered
by rule — the tooling is a template for other projects, and a copy that has not earned the threshold must keep
answering as it does today.

## D2. The profile is read, never assumed

`--profile <path>` overrides; `$ISSUES_PROFILE` is honoured when the caller exports it; otherwise the tree's own
`tools/tooling.json` is read through `git rev-parse --show-toplevel`. A profile that cannot be read is not an error:
the verdict line says the section is missing, which is a different statement from "the sheet was too close", and a
reader who confuses the two would conclude the rule had been shown to be safe.

## D3. The verdict is a line, not an exit code

`auto-answer: fires — …` or `auto-answer: none — <clause>` is the checker's last line; the exit code stays what it was
(0 readable, 2 usage, 3 self-contradicting). Two reasons. The rule's job is to report what the sheet says about itself,
and a person may still be answering a sheet the rule refuses to touch — a refusal that changed the exit code would
turn "the loop keeps running" into "the checker now gates the owner", which is the opposite of the change's intent.
And the caller already branches on the line: `answer.sh` reads its markers, the queue reads its markers, and a line is
what a log carries into evidence.

## D4. The winner is the row the sheet recommends

The rule compares numbers, so it would otherwise answer the sheet's recommended *transition* off whichever row scored
highest. Where those differ the sheet has changed its mind halfway, and reading a transition off one row while the
sheet names another is not that sheet's reading: the clause names both rows and leaves the fork to the person. The
sheet's own `**Recommendation: <option>**` line is the tie (`.pi/skills/answer-decision/references/answer-shape.md`),
and a sheet that states no recommendation line falls under the same clause rather than being read as agreeing by
silence.

## D5. The transition is the sheet's, the enablement is the profile's

The sheet carries `<!-- recommend: <outcome> -->`, the same marker the run writes beside a fork's question
(`tools/loop/evidence.sh:50`), so the two sheets a fork can be handed are read by one grammar. The profile's `outcomes`
decides which of the four transitions the rule may perform; `park` and `retire` are the first enablement because they
move the fewest things, `continue` follows once the shadow record shows no disagreement in that class, and `device`
never — it needs hardware. An outcome the profile holds back is not a defect in the sheet: the verdict says so and the
owner answers.

## D6. The answer records the arithmetic, not the verdict alone

A fired answer's `--decision` text carries the checker's `row:` lines and its verdict line, so the comment a person
reads afterwards holds the numbers the rule read. No new marker and no new writer: the decision text is already the
free-form field the answer comment is built from, and a second home for the same rows would be a second parser.

## D7. Where the rule is applied, and by whom

The answer path applies it, in the skill: `tools/issues/decision-sheet-check.sh` is run on the sheet before it is
presented, `fires` for an enabled outcome means no `ask_user` and an answer through `answer.sh`, and anything else
presents the sheet as today with the clause quoted in it. The checker stays a reader — a check that answered items
would be a writer behind the answer verb, and the tracker would then hold answers no verb wrote.

## D8. Contender floor

`runnerUpFloor` is the rubric's own `partial` floor (4). Without it a padded weak row buys a margin: a winner at 9
against a row at 2 shows a delta of 7 that says nothing about a contender, so the floor is read before the margin and
its own clause names it (`evidence/green-cases.log`, `decisions#theRuleCountsNoContenderBelowItsFloor`).
