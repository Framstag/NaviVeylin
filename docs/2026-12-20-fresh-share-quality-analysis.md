# Fresh-share analysis — does a cheaper session do worse work?

**Goal.** Decide whether the loop's archive can price the quality side of a spend lever: does the share of an item's
tokens the cache did not serve (its **fresh share**) predict how the item ended? If it does, an arm experiment has a
target and a direction; if it does not, the arms have nothing to find on this covariate and the epic closes as
measured.

**Date.** 2026-12-20. Re-take with `tools/loop-spend.py`, which since issue #1078 reads each item's spend beside the
outcome the run recorded for it (`guidelines/Backlog.recipes.md` §7b). The figures below are
`evidence/archive-outcome.log` (the output of `tools/loop-spend.py --quiet`) and
`evidence/fresh-share-coefficient.log` (the output of `evidence/fresh-share-coefficient.py` over the same run's
`tools/loop-spend.py --json`), both under the archived `fix-the-spend-joins-the-outcome` change.

## The numbers the join makes readable

Over the project's archive — 304 items with an event stream, 947 child sessions, 76 268 turns, 4 878.6 Mtok billed
(`LOOP-SPEND-TOKENS input=180944820 cacheRead=4660684520 output=36952121 total=4878581461`) — the by-outcome table,
token-weighted, where fresh is `input + output` and billed adds `cacheRead`:

```
LOOP-SPEND-OUTCOME result=done items=107 attempts=225 fresh=107094629 billed=2202323276 share=5
LOOP-SPEND-OUTCOME result=blocked items=83 attempts=154 fresh=59744230 billed=1224725328 share=5
LOOP-SPEND-OUTCOME result=cut items=39 attempts=87 fresh=30742363 billed=714073522 share=4
LOOP-SPEND-OUTCOME result=skipped items=65 attempts=107 fresh=17854742 billed=644301891 share=3
LOOP-SPEND-OUTCOME result=unknown items=3 attempts=0 fresh=974458 billed=50499952 share=2
LOOP-SPEND-OUTCOME result=falsified items=7 attempts=7 fresh=1486519 billed=42657492 share=3
```

Per item rather than per token — one item's weight, not one token's — the means read `done` 4.9 %, `blocked` 5.5 %,
`cut` 4.8 %, `skipped` 4.5 %, `falsified` 3.4 %, `unknown` 2.0 %. The item that ended `done` is neither the freshest
nor the stalest; it is the middle of the field, and the two ends of the field are one point apart on a 4.9 % mean.

The archive grows while the loop runs, so these are the figures of the run recorded in `evidence/archive-outcome.log`
and `evidence/fresh-share-coefficient.log`; a re-take moves them by a few tenths of a percent and moves no verdict.

## The coefficient

- **Pearson r between an item's fresh share and its ending `done`** — every item with a stream, n = 304, mean fresh
  share 4.897 %, 35.2 % of items `done`: **r = −0.002**.
- **Median split** — the 152 items below the fresh-share median (mean 1.96 %) ended `done` **36.8 %** of the time; the
  152 above it (mean 7.83 %) ended `done` **33.6 %** of the time. The 3.3-point gap runs in the direction a quality
  worry predicts and is well inside **one standard error** of a difference of two such proportions (5.5 points,
  z ≈ 0.6).
- **Attempts do not sort it either**: the `done` items averaged 2.10 run records, the `cut` items 2.23 — an item
  worked again was not the item that spent a larger share of its tokens fresh.

There is no coefficient here to price a lever with. Every outcome's fresh share is between 2 % and 6 % of what it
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
  counts the run records that name it. Three items of the archive carry no record at all (`unknown`, 3 items, 1 % of
  the bill), and a stream replaced by a re-run keeps the old run's attempt in the count.

## Decision

**The archive prices nothing for the quality side of a spend lever, and the arms have nothing to find on this
covariate.** The measured coefficient is −0.002 over 304 items; the median split's 3.3-point gap is well inside one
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
