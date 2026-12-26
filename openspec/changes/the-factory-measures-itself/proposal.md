# The factory measures itself — the checks the run cannot see

## Why

The tree proves that its checks **run**. Sixteen of them resolve a route, a citation, a label, a pin, a store
frame; twenty-six sensor rows compare a number to a bound. Almost none of them says whether the machinery they
guard is *working*, and the run's own report has no bound on the one resource that is actually scarce: the
person's reading.

Six facts, each readable in this tree today:

1. **Review is all-or-nothing.** `tools/loop/loop.conf` records `LOOP_REVIEW_DEFAULT=on` and
   `LOOP_PRE_GATE_REVIEW_DEFAULT=on`; the reviewer reads a doc edit and the native boundary with the same
   appetite, and `tools/loop/prompts/reviewer.md` carries no notion of what a diff costs to get wrong.
2. **Nothing measures whether review works.** The loop's archive records what the reviewer *cost* — 7 522 turns
   at 53.6 k tokens (`loop.conf`, measured 2026-11-03) — and no row records what it *missed*. A setting that has
   never been calibrated cannot be re-taken on evidence, only on opinion.
3. **A red run is attributed by hand.** `guidelines/BuildEvidence.md` §4d "Attributing a red run" is a human
   procedure; a case that flips on one tree and passes on the next has no row, so the question "is this red
   mine?" is answered by a person, every time.
4. **The gate's repetition is prose.** The same `loop.conf` note records 117 child sessions running the gate
   three times or more, and 61 % of spend landing after the first gate — as a paragraph, not as a condition. No
   row files an item whose shape causes the repetition.
5. **The person's queue is counted, never aged.** `LOOP_MAX_DECISIONS_DEFAULT=10` refuses a run when ten
   `agent/needs-decision` items are open; nothing bounds their age, and nothing ages the
   `agent/needs-shaping` items a run handed back for reshaping (skill `reshape-issue`).
6. **The factory's own seams are unguarded.** No check asserts that every prompt skeleton fences tracker text
   the way `reviewer.md` fences `<<<ITEM_DECISION`/`<<<ITEM_CHANGE`, though the loop reads tracker text as data
   and its children write; and no check asserts that the five `tools/loop/*-arm.sh` scripts share the write
   preconditions `tools/sensors/guard.sh` enforces for the sensors' run.

## What changes

Eighteen findings, filed as the tasks of this change and as its children on the tracker: eight sensor rows, nine
checks, and one validation of the shipped specification set.

**The proof a change carries is mechanical** — `diff-coverage` (a row on new-line coverage), an evidence
freshness class in `tools/loop/evidence-check.sh`, `tools/check-falsification.sh` (a guard test with no red is
refused), and an `archived-case-drift` row (an archived change's `**Case**:` no longer resolves).

**The loop measures its own outcomes** — `review-escape`, `flake-rate`, `gate-retries`, `fix-recurrence` and
`item-spend-outlier` rows, each a bound the archive already carries the data for.

**The person's queue is bounded and aged** — `decision-age`, `shaping-age` rows and
`tools/check-decision-shadow.sh` (the auto-answer set widens only while the shadow record agrees).

**The factory's machinery is checked** — `tools/check-review-tier.sh` (a risk tier decides whether a diff is
read), `tools/check-prompt-fence.sh`, `tools/check-arm-write-preconditions.sh`, a `sensor-liveness` row and a
per-skeleton `prompt-size` row.

**The shipped specification set is validated** — `tools/check-spec-validity.sh`, run in the offline gate beside
`tools/check-openspec-hygiene.sh`, which validates the deltas only.

## Impact

surface: the sensor registry, the loop's evidence check and prompts, three new `tools/check-*.sh` and the offline
gate's step list — `jq '.rows|length' tools/sensors/sensors.json && ls tools/check-*.sh | wc -l`

No compiled file and no Gradle suite: the paths are shell gates, the doc routes and `tools/look.sh`. Every new
row is filed as a child item and each is reversible on its own — a row that is reverted leaves the registry at
its previous row count, and a check that is reverted leaves the gate's step list one line shorter.

## Reopened 2026-12-26

This change was archived on 2026-12-15 with **1 of 22 tasks done**, and it archived its spec delta: the requirement
*A case that flips on one commit is reported* is in `openspec/specs/factory-self-measurement/spec.md`. The archive is
not evidence that the change's work landed — 17 of the artifacts its tasks name are absent from `main`:

    tools/sensors/metrics/{diff-coverage,fix-recurrence,review-escape,gate-retries,item-spend,decision-age,shaping-age,archived-case-drift}.sh
    tools/check-{review-tier,falsification,prompt-fence,decision-shadow,arm-write-preconditions,spec-validity}.sh
    tools/review-tiers.tsv, tools/tests/check-{falsification,spec-validity}-selftest.sh

Its eighteen child items (#1359–#1376 minus #1365) were excluded from the loop as `agent/excluded-settled` on the
strength of that archive; they are eligible again (`cleanup-todo`, 2026-12-26).

**No spec delta is carried.** The delta landed in the shipped specs at archive time, so carrying it again would add
that requirement a second time on the next archive. The remaining work is the tasks in `tasks.md`; when they are
done the change archives without touching the shipped specs.
