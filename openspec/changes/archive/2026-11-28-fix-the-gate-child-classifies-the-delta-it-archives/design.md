# Design — who classifies the capability a change introduces

## The root cause

`guidelines/FeatureList.md:175` states the rule — "a capability is classified in the change that writes its delta" —
and §9's first bullet states what a change owes for it. The check that enforces it reads an open change's delta specs
as well as the shipped set (`tools/gen-feature-list.sh`, the `delta_origins` block), so the line is due while the
change is open and a missing one is red at the gate: `--check-classification` prints `unclassified: N` and exits 1,
and `app/src/test/java/com/naviveylin/featurelist/ShippedSpecClassificationTest.kt` asserts the same set with the
message issue #914 quotes.

No phase of the loop is told to write that line. The change child writes the delta and can miss it — #898's did. The
tail is the child that reads the red, and both of its own rules refuse the repair: `tools/loop/prompts/worker-tail.md:12`
("you **do not** diagnose, plan, re-plan or repair") and `tools/loop/prompts/worker-tail.md:100` ("The tail writes no
path outside the change's `evidence/` directory"). The gate child is the one child left that may write the tree, and
`tools/loop/prompts/worker-gate.md:81` lists what its completion contains — the evidence, the mechanical pointer
check and the archive — with no classification in it.

## The single fix

Step 2 of the gate child's Phase E gains one item, between the pointer check (`b.`) and the archive (`c.`, which
becomes `d.`): read the capability ids under `openspec/changes/{{CHANGE_NAME}}/specs/`, read
`tools/feature-list/specs.json`, and append one line in the file's own one-line shape for each id the file does not
name — `area` from `tools/feature-list/areas.json`, `userVisible` and `surfaces` from the requirement the delta
writes. The arm is bounded on three sides, and each bound is a clause the case asserts: no id this change does not
introduce; no area the catalogue does not hold; and any second red "is not this step", staying the gate's red and the
item's `blocked` verdict. It runs before the archive so the ids are read from the change's own delta directory, and
before the gate so the gate's one run measures a tree in which the line is present.

The one-child shape carries the same arm: `tools/loop/prompts/gate-own.md`'s completion gains it between the
pointer check and the archive, so both skeletons a child can be handed its gate by name the line — the pre-gate
review's blocking finding, since that shape hands the archive to the same child and owed the line by no phase.

The row's values are the human judgement `guidelines/FeatureList.md` §4 calls the classification, and the arm is
where it can be made cheaply: the child that completes the change holds the delta's requirement text and the area
catalogue, and neither the tail nor a later item does. The two ids of #898 are the shape — `settings-surface` is
user-visible on both surfaces, `settings-taxonomy` is a placement rule and is not — which is a judgement and not a
lookup, and it is why the arm must not be mechanical.

## Alternatives the evidence eliminated

- **The item's own fix line: a repair arm for the tail.** It asks the tail to append the row, re-run the
  classification leg and hand back a gate line. Three rules of this tree refuse it. The tail's brief
  (`tools/loop/prompts/worker-tail.md:12`) is that it repairs nothing; its write ban (`:100`) exists because the tree
  the gate measured and the tree a round reads have to be one (issue #837), and a row appended after the gate is a
  tree no gate measured. And the red #898 met was not `--check-classification` alone but the Gradle leg
  (`ShippedSpecClassificationTest`), so the arm the item describes would not have fired on the item's own evidence: a
  "re-run that one leg" arm re-runs the gate or composes a gate line out of one leg's tally and the old gate's other
  lines, which is a claim the run cannot verify against the tree.
- **A mechanical default row.** `area`, `userVisible` and `surfaces` are, by `guidelines/FeatureList.md` §4, "the
  only human judgement" in this document set; a default would classify a placement rule as a user-visible capability
  and publish it. The arm names the fields and their source instead.
- **A repair in the run's script.** The row needs the judgement above, so no `tools/*.sh` can take it; the script can
  only run the check the gate already runs.

## Blast radius

Two prompt skeletons, one guideline section and one test file. `tools/loop/prompts/worker-gate.md` — step 2 gains `c.`
and its `c.` becomes `d.`; the file is rendered as `worker-gate-prompt.md` by `run_child` and read by no other code.
`tools/loop/prompts/gate-own.md` — the completion paragraph gains the same bounded arm between the pointer check and
the archive.
`guidelines/FeatureList.md` §4 — one clause, in the bullet that already states who owes the line. No number, figure or
section-size claim moves with it, so `tools/check-doc-values.sh` and `tools/check-doc-routes.sh` read it as prose.
`tools/loop/tests/loop-cases.sh` — two bodies, two `LOOP_SHELL_CASES` rows and two dispatch arms; the suite's own
declared count moves with them, and `driver#everyCaseDeclaresTheFilesItCanReach` is the case that reads the
declarations they carry. `tools/loop/prompts/worker-tail.md` is not edited: the tail's refusal to repair is what the
fix keeps, and the second case asserts that its prompt names no classification write.

## Rollback

Revert the five files. Nothing in the engine reads the arm, no archive has moved, and the classification file is
untouched by this change; a reverted tree is the base commit's behaviour, where the arm does not exist, and
`LOOP_WORKER_PROMPT_MAX_BYTES` back at 29 000 is the bound the base prompt fits.

## What this change does not do

It does not make the gate green on a classification the change child got wrong in a way the arm cannot place — an id
outside the delta, or an area the catalogue lacks, still blocks. And it does not repair the `specs.json` merge
conflict `openspec/changes/archive/2026-11-19-settings-taxonomy-and-surface/evidence/review-round-2-blocking-finding-fixed.md`
records: that is a stale-base question and not this rule.
