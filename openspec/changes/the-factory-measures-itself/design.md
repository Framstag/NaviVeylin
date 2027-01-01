# Design — the factory measures itself

## The one sentence the eighteen findings share

Every check this change adds answers a question a person currently answers by reading: *is this diff worth my
attention*, *did the review I paid for work*, *is this red mine*, *is this test able to fail*, *is that claim
still true*, *does the decision queue need me now*. The tree's checks answer "does the tree obey its own rules";
these answer "is the machinery that obeys them earning its cost". The two sets are the same mechanism — a
declared row for a recurring condition, a script that refuses an artifact at the point it is written — and they
land in the same two places, so one change holds them.

## Why rows and not one check per question

The registry (`tools/sensors/sensors.json`) already carries every field a measurement needs: the command, the
cadence, the bound, the consecutive count, the owning class and category, the fingerprint fields, the recurrence
bound, the per-run filing ceiling. A condition that is a *number over time* is a row and owes no new engine
(design D9/D12 — a row is data, and a second project adapts the registry, not the engine). A condition that is a
*refusal at write time* is a `tools/check-*.sh`, because a row cannot refuse a commit and a check cannot age.

Three of the eighteen are neither: `evidence-check.sh` grows a class (C7), `diff-coverage` reuses the Kover
report the coverage row already consumes, and `prompt-size` is one row shape read per skeleton rather than one
row per file — the skeleton list is the loop's own, and a project that adds a prompt should not have to add a
row to be measured.

## The choices that cost something, and the alternatives that lost

**A review tier table is a new file of judgement.** The alternative — infer risk from the diff's size — was
rejected: a one-line change to the favourite-persistence lock or to the Car host's send path is the most
expensive thing in this tree to get wrong, and a size rule would call it cheap. The tier therefore reads the
path→rules map that already exists (`tools/doc-routes.json`) and a small committed table beside it, so a change
that touches a tier-1 path is one diff away from the same rule the routing table already names.

**`review-escape` measures a correlation, not a cause.** An item reopened a week later may have been reopened for
a reason the reviewer could not see. The row therefore files only a *count per class and per review shape*, never
a claim about an individual round, and its body says so. That is the same discipline the sensors already keep:
the issue is the measurement history, the reader draws the inference.

**`flake-rate` needs a tree identity, and the archive has one.** Every gate run is recorded against the commit
under test (`.pi/issue-loop/items/*/events.jsonl`, and CI's own run for the same commit), so a case red then
green *on one commit* is a fact, not a guess. A case red on two different commits is never a flake in this row's
reading, which is what keeps the row from becoming noise.

The commit under test is the whole `LOOP-GATE-TREE` line and not its `head=` alone: every item of one run shares
the run's base, so two items agree on `head=` and differ only in `diff=` — their deltas. A case that fails in one
item's tree and passes in the other's is two deltas, and reading the head alone files those as flakes: items 1350
and 1351 gate at `head=a29da4d2` and differ only in their diff, and the head-only reading reports
`clean#aChangeWorkedInSlicesIsKept` and its siblings as flakes on that commit. With the diff in the identity that
pair disappears, and the case the row exists for is the tree measured twice — a gate re-run before anything
moved — which the archive does carry (items 979, and 1066 with 1067, each measured one tree twice).

LOOP-ROUTE: guidelines/BuildEvidence.md §4d

Evidence for task 2.2: `evidence/red/flake-aCaseThatFlipsOnOneTreeIsReported.txt` runs the case against the
harness extracted from HEAD, where `flake-rate` is a name no row and no script carries (`no such case`, exit 2);
`evidence/green/flake-aCaseThatFlipsOnOneTreeIsReported.txt` runs it here (PASS) beside a 120-day read of this
project's own archive, which shows the rule finding real flips. §4d's own sentence naming this row is task 6.2's,
so this change's §4d edit is owed there rather than here.

**The fence check refuses rather than reports.** Every other check in this tree reports a path the tree does not
hold and refuses nothing (issue #281). This one refuses, because the failure it prevents is not a stale citation
but a tracker text that reached a writing child as an instruction — and a report of that is a report after the
write. The refusal names the prompt file and the field, and the mutation set unfences one field to prove the case
notices.

**`check-spec-validity.sh` validates the shipped set, and stops there.** The OpenSpec CLI exits `0` on a shipped
spec with a warning (the tree's own note: `openspec validate <id> --type spec` only warns), so a spec that loses
a scenario or a requirement's body can only be read by `--strict`. The check runs that strict validation over
`openspec/specs/**` and the open deltas, plus the three classes the CLI cannot see: a delta that creates a
capability without a `## Purpose`, a `MODIFIED` block that omits a scenario the shipped spec still carries, and a
requirement with no scenario. It does **not** judge a requirement's meaning — that is the reviewer's, and a body
reading rule once mis-voted 48 of 49 verdicts (`guidelines/Backlog.md` §6).

## What each new row must declare, so the registry stays honest

- `consecutive: 2` for every number that can move with one change (a size, a rate, a percentage); `1` for a
  condition that is a fact once (a case that flipped on one commit, a skeleton that is over its recorded size).
- A `baseline-multiple` bound where the number is a multiple of a recorded figure (`item-spend-outlier` against
  the class median), so a re-tuned figure moves one recorded value and not the row. `diff-coverage` names its
  floor instead (`below-floor 80`): the recorded decision of 2026-12-14 fixed it above the module's 70 rather
  than as a multiple of that row, so the two figures move independently.
- `maxFilings` where one run can hold many conditions of the same shape (`flake-rate`, `gate-retries`), so a
  mis-fitted bound costs one summary item rather than one item per condition (issue #666).
- A fingerprint over the *condition* — the case, the path, the class, the prompt field — never over the check
  that reported it (issue #257's reading).

## The bounds, and why each is where it is

| row | bound | why that figure |
|---|---|---|
| `diff-coverage` | below 80 % of new lines | the module floor is 70; a change is expected to prove more of itself than a whole module does |
| `archived-case-drift` | > 0 | a resolution either finds the harness or it does not |
| `review-escape` | > 5 % of closures in a class | 5 % of a class's closures is above the count one reopened item produces, so one escape is named and not alarmed on |
| `flake-rate` | > 0 per week per case | the same case, the same commit, two verdicts is never normal |
| `gate-retries` | items with ≥ 3 gate runs > 5 % of a run | the recorded 117 sessions are the shape, not the rate |
| `fix-recurrence` | > 2 per month | the same cause fixed twice in a month is a missing rule |
| `item-spend-outlier` | > 3× the class median | three times the median is not a large item; it is a differently-shaped one |
| `decision-age` | > 72 h | the ceiling of ten refuses a run; an unanswered question should not outlive three days |
| `shaping-age` | > 7 d | a reshaping is a planning act, and a week is one planning cycle |
| `sensor-liveness` | > 60 d | the point at which a scheduled workflow is disabled for repository inactivity |
| `prompt-size` | > the recorded per-skeleton figure | recorded per file, not one ceiling, so a small prompt pays no headroom |

## Rollback

Each item is one commit. A row is removed from `sensors.json` and its metric script deleted — the registry's own
completeness guard (`guard.sh`, code 9) then passes at the smaller row count. A check is removed from
`tools/check-*.sh`, from the offline gate's step list and from the case-name harness rows; the tree it guards is
unaffected, because a check writes nothing but a refusal. `evidence-check.sh`'s new class is behind its own
condition in the file's check list, so the old reading is one line away.

## Open decisions

none
