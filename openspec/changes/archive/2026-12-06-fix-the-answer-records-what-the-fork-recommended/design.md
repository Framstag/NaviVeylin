# Design — the answer carries the fork's recommendation beside the person's outcome

## The absence

`tools/issues/answer.sh` builds the comment that records an answer out of three parts: the `Decision: ` line, the
marker that binds it to the question it answers, and — for a park — the park's own mark. All three are the person's
half of the fork. The fork's half, what its own recommendation named, is written nowhere: `tools/issues/lib.sh` carries
no marker for it and no reader, and the search for the word over `tools/issues` finds the guideline and the tests only.

So the record a person's answer leaves cannot answer the one question a threshold needs: would the rule have agreed?
The sheet that held the recommendation is a session artifact and is archived nowhere, which is why the disagreement
rate over the forks already answered cannot be recovered by reading the tracker.

## The single fix

The recommendation is recorded **where the fork is made**. The escalation comment that poses a fork may carry its
recommendation as a marker line naming one of the four outcomes an answer performs:

```
<!-- recommend: device -->
```

`answer.sh` reads it off the same escalation comment it already reads the question from, through one reader,
`issues_recommendation_of`, and appends three lines to the answer comment: what would have fired, what it would have
answered, and what the person did. `--recommended <outcome>` states the outcome for a fork whose escalation carries no
marker, and it wins over the marker, because the sheet in the answerer's hand is the later reading of the same
recommendation.

`none` is written rather than nothing when no recommendation is recorded, so an unshadowed answer stays in the
sample's denominator and a missing line is never mistaken for an answer written before the shadow existed. `fired: no`
states the same fact in the vocabulary the item's own text names.

The lines ride in the answer comment, written before the state change, because the answer path already orders it that
way: the comment lands first, the transition after. One body holds both halves, and a reader compares two lines of it
rather than joining two comments that may be an answer apart.

## Why the four answer outcomes, and not the sheet's brackets

A sheet's score block names `full|recounts|partial|no` — how well an option closes the observation. A threshold is set
against *which answer a rule would have given*, so the quantity compared has to be the answer verb's own four
outcomes. Recording a bracket would compare a number with a different number, and the escalation's second option was
refused for exactly that.

## Blast radius

Four files: two under `tools/issues/`, its case suite and one fixture, plus the guideline section that owns the rule.
No reader changes. `decisions.sh` prints the question, the work package quotes the answer, `check-metadata.sh` reads
labels and body markers — none of them reads a shadow line, so no label, status, listing or queue reading moves when one
is written. The marker is optional on every escalation that exists today, so the items already filed and already
answered keep their present shape and their present tests.

## Rollback

Delete the three prefixes and the reader from `lib.sh`, the marker read and the appending block from `answer.sh`, and
the paragraph from `Backlog.recipes.md` §8. Comments written meanwhile stay valid: a shadow line is text in a body, no
parser reads it, and an answer comment without one is the shape this change found.

## Alternatives the evidence eliminated

- **Wait for the derive seam and write the lines from the rule itself.** The escalation's first option. The owner's
  recorded decision refused it: it invents no rule, but it postpones the sample until a seam that may not land, and the
  sample is what sets the threshold the seam is wanted for.
- **Record the sheet's own bracket outcome** (`full|recounts|partial|no`). Cheap, but it records a different quantity
  than the threshold needs and has to be rewritten once the seam exists.
- **Withdraw the item and let the rule's own firing record be the sample.** Then the threshold is set with no
  disagreement evidence at all — the case the item was filed to prevent.
- **Recompute the recommendation at answer time from the sheet.** The sheet belongs to the session that presented it,
  which need not be the session that answers; a marker in the escalation is the copy both sessions can read.

## Where the rest of the proof is

The case suite `tools/issues/tests/issue-tooling-cases.sh` owns the change's falsification: each of the four scenarios
above names one case, and each case asserts the lines' own text rather than that the verb exited zero.
