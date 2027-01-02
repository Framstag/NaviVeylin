# Design — The run's report counts a landing the remote never received as landed, so a reset base keeps a closure that cites work it does not hold

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Root cause

`tools/loop/report.sh`'s landings figure reads each item's recorded `merged.branch` and `merged.sha` and never
compares the commit with the base's remote-tracking branch (`refs/remotes/origin/<base>`), so a landing commit
`origin/main` never received is counted as a landing and a reader of the report has no sentence naming it.

## The single fix

Before the `landings:` figure is computed, `tools/loop/report.sh` reads `refs/remotes/origin/<base>` through
`loop_base_ref` and, for every item with a branch and a `merged.sha` that resolves in the tree, tests whether the
commit is an ancestor of that remote-tracking ref (`git merge-base --is-ancestor`). A commit the ref does not carry
is removed from the counted landings and named on the `landings:` line as unpublished with its item, branch and
commit. A landing whose commit the ref carries stays counted; a record with no `merged.sha`, an unresolvable sha, or
a tree with no remote-tracking ref is left to the line's existing reading and never fails the report, matching the
recorded decision of 2026-12-18. The rule is stated in `guidelines/Backlog.recipes.md` section 7e.

## Blast radius

One inline comparison block in `tools/loop/report.sh`; it reads the remote-tracking ref only, never fetches and
never calls the tracker. Two cases (`land#anUnpublishedLandingIsNamed`, `land#aPublishedLandingIsCounted`), their two
dispatcher arms, two mutation records (1464.1, 1464.2), the `layout.tsv` bounds the two grown files need, one
`shared.tsv` row's reader column and one paragraph in `guidelines/Backlog.recipes.md` section 7e. No compiled file
changes, so the structural checks and the shell suite stand in for the build gate.

## Alternatives eliminated

- **Refusing a base ahead of its remote in the pre-flight** is the other half of split item #1441 and belongs to
  #1463 (`the-base-ahead-of-its-remote-is-refused`); this child owns only the report's reading.
- **Failing the report when `merged.sha` is absent or cannot be compared** is rejected by the recorded decision of
  2026-12-18: an absent commit is a closure the record cannot judge, so it stays a record with no commit and no
  unpublished figure.
- **Fetching the remote before comparing** would turn a state-only report into a network read; the report reads
  only the remote-tracking ref already in the tree, as the pre-flight does.

## Rollback

Remove the comparison block before the landings figure in `tools/loop/report.sh`, drop the two cases and their
dispatcher arms, the two mutation records, restore the `layout.tsv` bounds, restore the `loop_base_ref` reader
column in `tools/loop/shared.tsv`, and remove the paragraph from `guidelines/Backlog.recipes.md` section 7e. No
state schema changes.

## Open decisions

none
