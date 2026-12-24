# Design — A base that carries an unpublished landing is not refused before the first item, so the next reset drops it silently

## Root cause

`tools/loop/run.sh`'s pre-flight, before the pre-screen is paid for, reads no comparison between the base branch
and its remote-tracking base branch (`refs/remotes/origin/<base>`). A base branch that carries commits the remote
never received is therefore worked on as though it were current, and a later `git reset`, `git checkout -B` or
tidy-up drops them while the tracker still cites the landing.

## The single fix

Step 4c in `tools/loop/run.sh`: when `refs/remotes/origin/<base>` exists, count commits in
`origin/<base>..<base>`; if any, refuse at exit 5 before the pre-screen, print the unpublished commits and
`git push origin <base>`, record the refusal in the run's stop reason and print the report. The event rows are
`refuse-base-ahead` and `refuse-publish-command` in `tools/loop/events.tsv`. The rule is stated in
`guidelines/Backlog.recipes.md` section 7d.

## Blast radius

One guard block in `tools/loop/run.sh`; it reads the remote-tracking ref only, never fetches. A project with no
`refs/remotes/origin/<base>` is not refused. One case and its index row/arm, one mutation record, two event rows
and three `layout.tsv` bounds.

## Alternatives eliminated

- Recording the unpublished landing instead of refusing it: the split item #1441 assigns the record and report
  half to #1464 (`a-landing-the-remote-lacks-is-named`); this child owns the refusal.
- Publishing the base automatically: the recorded decision (2026-12-18, "What about a base a person advanced by
  hand?") is that the run refuses and prints the commits and `git push origin <base>`, and the person publishes
  them.

## Rollback

Remove the step 4c block from `tools/loop/run.sh` and the two event rows, drop the case, its index arm and the
mutation record, and restore the three `layout.tsv` bounds. No state schema changes.

## Open decisions

none
