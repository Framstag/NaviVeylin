# Design — the score block the sheet ends in

## The root cause

The sheet carries one number per option and, in the option block, the reading that number is supposed to come from
("Does it solve it"), but the two name different things: the option says *full*, *partial* or *no* while the rubric
says six anchors of points, and the sheet's last table is identified only by being last. So "the number agrees with
the sheet" is a rule of prose — stated in `SKILL.md` section 7 and in the spec, kept by whoever writes the sheet, checked by
nobody. A caller cannot read the block without guessing, and cannot read the numbers without re-judging them.

## The single fix

One vocabulary of four **outcomes**, the rubric's own brackets, used on both sides of the number:

| outcome | points | what the sheet's columns say |
|---|---|---|
| `full` | 8–10 | closes the observation in full; 10 with nothing owed and a Low risk, 8–9 with one of a named residue or a Medium risk |
| `recounts` | 6–7 | closes it, but the cause is re-counted, or it buys work that is undone later |
| `partial` | 4–5 | a residue the item still owes and the cause survives |
| `no` | 0–3 | the observation stays, the option buys the symptom, or its risk is unowned |

The option block states that word; the sheet's last block repeats it beside the number and the anchor, and is marked
by the line `<!-- decision-scores -->` so it is found rather than guessed at. `tools/issues/decision-sheet-check.sh`
is the reader of the two: it prints one `row:` line per option, or `escalates:` naming the row and the bracket its own
columns imply, and exits `3`.

The block is **optional**. No marker line means the sheet is answered exactly as it stands — the whole point of the
"the loop keeps running" clause, and the reason the check cannot be a precondition inside `answer.sh`: the answer path
must not need a sheet to be laid out by a reader that writes the block.

## Blast radius

- `.pi/skills/answer-decision/SKILL.md` section 6 (one more option line) and section 7 (the block, the brackets, the check).
- `.pi/skills/answer-decision/references/answer-shape.md` — the option template and the last block; the skeleton is
  what a reader fills, so the block is written where the shape is.
- `guidelines/Backlog.md` §5 — the paragraph that owns the sheet's shape gains the outcome sentence, the marked block
  and the escalation, and its list of cases gains the three.
- `openspec/specs/decision-queue/spec.md` "An option carries a score…" — the table's columns and the escalation.
- `tools/issues/decision-sheet-check.sh` — new; `tools/issues/tests/issue-tooling-cases.sh` — 3 cases added, 1
  rewritten (`decisions#everyOptionCarriesAScore` now asserts the marker and the four columns).
- No compiled file, no Gradle source, no fixtures: the delta is one shell verb, the prose that states the shape, and
  the cases that hold both.

## Nothing is refused by accident

- A sheet with no block → exit 0, `scores: absent — the sheet answers as it stands`.
- A block with a row that is short of columns, an unknown outcome, a non-integer or out-of-range number, a number
  outside its bracket, or no anchor → all five escalate with the row and the reason; the first message names the row,
  the second the bracket, so a reader that only prints its output still tells an owner what to change.
- A block whose marker stands but whose table is empty → escalate, because a marked block with no row is a sheet
  claiming a score it does not print.
- Nothing in the verb reads the option blocks, so the sheet's prose and the block can be checked by one command and
  the option's `Outcome` line stays the writer's statement — the reader repeats it rather than deriving it.

## Rollback

`git revert` of one commit, plus the archive move. The check is a new file nothing else calls (`answer.sh` does not
source it), so deleting it leaves the answer path exactly as it was on the base; the prose edits are additive to the
skeleton and §5, and `decisions#everyOptionCarriesAScore` is the one case that would go back to the old header.

## Alternatives the evidence eliminated

- **Derive the number rather than state it** — rejected: the rubric's 8–9 vs 10 split and 0–1 vs 2–3 split are two
  separate clauses of the same outcome, and a derivation would have to read the risk level and the strategic view out
  of prose that is not machine-readable. The bracket is the half that can be decided by a machine; the item said so.
- **Refuse in `answer.sh`** — rejected: `answer.sh` takes the decided text, never the sheet, and making the answer
  path depend on a sheet's layout turns a rendering improvement into a gate on the owner's act.
- **A sixth column ("recommended?")** — rejected: the recommendation rule is already a spec clause with its own case
  (`decisions#theScoreTableReadsItsDeltas`), and a second place that says which row wins is the duplicate this change
  exists to avoid.
- **Two more outcomes (the rubric's six anchors)** — rejected: the anchors differ by residue and risk, which the
  sheet's other columns already carry; using them as the outcome vocabulary would make the block a copy of the rubric
  rather than a reading of the option.
