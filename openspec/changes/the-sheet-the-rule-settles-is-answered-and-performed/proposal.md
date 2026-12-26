# The sheet the rule settles is answered, performed, and asked once

## Why

`the-run-answers-what-it-can-decide` shipped the rule that answers a decision sheet without a person, and it has
never fired. Measured on this host, `decision-answered` appears **0 times** in the run log, and every escalation
that a scorer settled stayed a candidate and came back the next run.

Three gaps, each of which makes the others invisible:

1. **Nothing writes the block the rule reads.** `tools/loop/run.sh` skips a sheet that carries no
   `<!-- decision-scores -->` block, and the only writers of that block in the tree were three hand-made sheets
   under `tools/scratch/`. The worker prompt asks a child for `LOOP-DECISION` and `LOOP-RECOMMENDS` and never for
   the block the reader needs.
2. **The answer is recorded and nothing is performed.** `tools/issues/answer.sh` sets its `outcome` from a verb
   (`--continue`, `--device`, `--park`, `--retire`); `--recommended` records what the fork's own arithmetic would
   have answered and *applies nothing*. The loop handed the reader `--recommended` alone, so an item the rule had
   settled was commented on, kept `agent/needs-decision`, and stayed a candidate.
3. **The repeat was assumed, and is not there — falsified.** A skip over an already answered comment was written
   first and removed again: `mutation 1749.2` showed the case passes without it, because the rule reads the *last*
   comment and, once the answer is written, that is the answer rather than a sheet. Nothing else is owed: an
   auto-`park` repeats nothing while the item keeps its label and its place in the queue.

## What changes

- The worker prompt states the block a `LOOP-DECISION` owes when `LOOP-RECOMMENDS` names `park` or `retire`: the
  two lines `tools/issues/decision-sheet-check.sh` reads before the table, and the table itself with the bracket
  each row's outcome implies.
- The loop performs the transition the sheet's own recommendation names: `--park`, or `--retire` carrying the
  arithmetic's rows as the closure's evidence.

## Impact

`tools/loop/prompts/worker.md`, `tools/loop/run.sh` (`answer_what_the_rule_settles`), one case. No new state: the
rule reads `.comments[-1].body`, which the candidate pass already fetches, and the answer it writes is the comment
that follows the sheet. Nothing closes: a `park` keeps the item and its label for a person.
