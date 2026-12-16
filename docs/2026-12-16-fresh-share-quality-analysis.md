# Fresh-share analysis — does a cheaper session do worse work?

**Goal.** Decide whether the loop's archive can price the quality side of a spend lever: does the share of an item's
tokens the cache did not serve (its **fresh share**) predict how the item ended? If it does, an arm experiment has a
target and a direction; if it does not, the arms have nothing to find on this covariate and the epic closes as
measured.

**Date.** 2026-12-16. Re-take with `tools/loop-spend.py`, which since issue #1078 reads each item's spend beside the
outcome the run recorded for it (`guidelines/Backlog.recipes.md` §7b). The figures below are
`evidence/archive-outcome.log` and `evidence/fresh-share-coefficient.log` of
`openspec/changes/fix-the-spend-joins-the-outcome`, both the output of a command this tree carries.

## The numbers the join makes readable

Over the project's archive — 242 items with an event stream, 817 child sessions, 66 520 turns, 3 833.2 Mtok billed
(`LOOP-SPEND-TOKENS input=168695339 cacheRead=3633578222 output=30891067 total=3833164628`) — the by-outcome table,
token-weighted, where fresh is `input + output` and billed adds `cacheRead`:

```
LOOP-SPEND-OUTCOME result=done       items=92 attempts=191 fresh=102651490 billed=1983916489 share=5
LOOP-SPEND-OUTCOME result=blocked    items=65 attempts=121 fresh=53928337  billed=953343863  share=6
LOOP-SPEND-OUTCOME result=cut        items=39 attempts=85  fresh=31079558  billed=715465181  share=4
LOOP-SPEND-OUTCOME result=skipped    items=37 attempts=55  fresh=9362165   billed=83380772   share=11
LOOP-SPEND-OUTCOME result=unknown    items=4  attempts=0   fresh=1268542   billed=62032444   share=2
LOOP-SPEND-OUTCOME result=falsified  items=5  attempts=5   fresh=1296314   billed=35025879   share=4
```

Per item rather than per token — one item's weight, not one token's — the means read `done` 5.3 %, `blocked` 6.3 %,
`cut` 4.8 %, `skipped` 6.1 %, `falsified` 3.8 %, `unknown` 2.1 %. The item that ended `done` is neither the freshest
nor the stalest; it is the middle of the field, and the two ends of the field are three points apart on a 5.5 % mean.

The archive grows while the loop runs, so these are the figures of the run recorded in `evidence/archive-outcome.log`
and `evidence/fresh-share-coefficient.log`; a re-take moves them by a few tenths of a percent and moves no verdict.

## The coefficient

- **Pearson r between an item's fresh share and its ending `done`** — every item with a stream, n = 242, mean fresh
  share 5.537 %, 38.0 % of items `done`: **r = −0.021**.
- **Median split** — the 121 items below the fresh-share median (mean 2.12 %) ended `done` **40.5 %** of the time; the
  121 above it (mean 8.95 %) ended `done` **35.5 %** of the time. The 5.0-point gap runs in the direction a quality
  worry predicts and is well inside **one standard error** of a difference of two such proportions (6.2 points,
  z ≈ 0.8).
- **Attempts do not sort it either**: the `done` items averaged 2.08 run records, the `cut` items 2.18 — an item
  worked again was not the item that spent a larger share of its tokens fresh.

There is no coefficient here to price a lever with. Every outcome's fresh share is between 2 % and 11 % of what it
billed, the spread across outcomes is smaller than the spread within any one of them, and the two-outcome regression
is indistinguishable from zero.

## What this cannot say

- **It is not causal, and the design forbids causality.** No arm was randomised: the archive's items were chosen,
  worked and reworked as the run's own queue, gate and review decided, so an item's outcome and its fresh share are
  both consequences of the same item. A high-fresh item is one whose *thinking* was a larger share of its bill — which
  is a property of the work, not of a lever.
- **Item difficulty dominates the variance, and the covariate is confounded with it.** The archive's age settings and
  its checkpoints changed over the period (`tools/loop/loop.conf`, the run records' own `roleModels`), so "took fewer
  re-read tokens" is inseparable from "was worked by a different configuration on a different item mix". The
  by-outcome rows above are therefore not comparable *eras*; they are comparable *endings*.
- **Fresh share is a reporting ratio, not a quality measure.** Output is thinking plus text; a longer deliberation
  raises the fresh share at constant quality, and a session that reads less raises it too. The measure would need to
  be split before it could be read as "efficiency".
- **The streams are overwritten per item.** An item's `events.jsonl` is the last run that worked it, and `attempts`
  counts the run records that name it. Four items of the archive carry no record at all (`unknown`, 4 items, 2 % of the
  bill), and a stream replaced by a re-run keeps the old run's attempt in the count.

## Decision

**The archive prices nothing for the quality side of a spend lever, and the arms have nothing to find on this
covariate.** The measured coefficient is −0.02 over 242 items; the median split's 5.0-point gap is well inside one
standard error; and the confounders above are not small beside the effect. So the epic's question — *does a cheaper
session do worse work* — is **answered as measured, with a null**, and it is not answered by an arm experiment on this
design: an arm would have to make the fresh share move in a direction this archive cannot name.

What an arm would need if it were run anyway, for the record: **40–100 items per cell** (the epic's own estimate), one
cell on the cheaper configuration and one on today's, randomised by item rather than by day, with the item's `result`
as the outcome and the fresh share as a covariate recorded at the same time — and its verdict read as a difference in
`done` rate with its own confidence interval, never as a difference in tokens.

## Re-taking this

```bash
python3 tools/loop-spend.py --items .pi/issue-loop/items            # the table, by outcome
python3 tools/loop-spend.py --items .pi/issue-loop/items --quiet    # the LOOP-SPEND-OUTCOME lines a document quotes
python3 tools/loop-spend.py --items .pi/issue-loop/items --json     # perItem carries result, verdict and attempts
bash tools/loop/tests/loop-spend-selftest.sh                        # the join's own cases, on a fixture with fixed arithmetic
```

A re-take that moves this decision owes the same three things this one had: the table as the tool prints it, the
coefficient with its n, and the limits in the same breath as the number. If a later archive shows a coefficient that
survives the confounders, the finding is filed as an item with these lines as its evidence — a study never authorises
an arm.
