# The answer records what the fork's own recommendation would have answered

- LOOP-ROUTE: guidelines/Backlog.recipes.md §8

## Why

The tracker holds items that have carried `agent/needs-decision`, and not one of them records whether the rule would
have answered the same way the person did. A decision sheet is a session artifact archived nowhere
(`.pi/issue-loop/items/<n>/` holds prompts, reports, reviews and tallies, no sheet), so the disagreement rate cannot be
reconstructed after the fact: replaying the rule over that set means regenerating a sheet per item, which is what the
item refuses to pay.

The absence is in the answer verb. `tools/issues/answer.sh` composes the answer comment from the decision line, its
`<!-- answers: … -->` marker and, for a park, `<!-- park -->`. It reads the escalation comment for the question the
answer binds to (`issues_question_of`), and it carries nothing of what that escalation recommended — so the one record
every answered fork leaves behind says what the person did and never what the fork's own recommendation named. Nothing
in `tools/issues/lib.sh` reads a recommendation at all.

## What changes

- `tools/issues/lib.sh` — the three shadow prefixes (`Shadow-would-have-fired`, `Shadow-would-have-answered`,
  `Shadow-answered`) and `ISSUES_RECOMMEND_MARKER`, the `<!-- recommend: <outcome> -->` line a fork's escalation
  carries, plus `issues_recommendation_of`, which returns one of the four outcomes off that line or the empty string.
- `tools/issues/answer.sh` — `--recommended <continue|device|park|retire>` states the outcome for a fork whose
  escalation carries no marker (and wins over it), and the answer comment then carries the three shadow lines.
- `guidelines/Backlog.recipes.md` §8 — states the record, the marker and that nothing reads the lines back.
- `tools/issues/tests/issue-tooling-cases.sh`, the fixture `decision-recommended` and
  `tools/issues/tests/shadow-mutations.json` (with its `LOOP_GATE_SUITES` entry in `tools/loop/loop.conf`) — the cases
  the delta names and the mutations that falsify them.

## Capability

`decision-queue` — one added requirement with four scenarios. Nothing else in the queue moves: the lines are the
sample, never a state.
