# Design — one snapshot, and the fallback that keeps today's failure direction

## D1. One read, keyed by issue number, in the file the reader already calls

The snapshot is built once per round by `loop_issues_snapshot` (`tools/loop/lib.sh`) and kept as one file per issue
under a private temporary directory (`TMPDIR`), because a lookup that re-parses one document pays a `jq` start and a
half-megabyte parse per candidate — measured 2026-12-07: 138 candidates read that way bought nothing (163 s against
161 s), while one file per issue read 161 s → 85 s. `loop_issue_json` keeps its contract exactly: a read with no
`--comments` that the snapshot holds is answered from it, and everything else is the call it always made.

## D2. The snapshot is a map into the JSON `gh issue view` prints, not a second vocabulary

The fixture `gh` now projects `issue list` to the fields named after `--json`, as it already did for `issue view`,
because a snapshot built from `list` must answer the JSON a `view` would. Without that the stub would make the two
paths agree for the wrong reason — it served whole fixture objects — and a reader that asked for a field `list`
would not carry could pass here and fail live (the reason the `view` arm projects to the named fields, #196).

## D3. The state is not named, and the escape hatch is the tracker

`gh issue list` defaults to the open set, which is what a candidate is, so the call names no state. Writing the word
would put one of the project's status values in the engine, which `tools/check-portability.sh` refuses as a leaked
project value (`--state <value>`); the engine's other reads pass `--state all`, a value the CLI owns and no namespace
declares. A snapshot that cannot be built, a read that asks for comments, and a number the snapshot does not hold all
go to the tracker, so the worst case is the run that existed before this change.

## D4. The three cases the snapshot supersedes establish their own scenario

An item a snapshot carries cannot be unreadable on its own: a tracker that cannot answer for one candidate fails the
list read instead, which is a different state (the whole-read refusal). So
`prescreen#oneUnreadableCandidateDoesNotStopTheScreen`, `prescreen#anUnansweredTrackerIsNotAnEmptyQueue` and
`run#aFailedPreScreenRecordsItsStopReason` refuse the snapshot read first — the shape a dead tracker has — and then
read per candidate. The alternative, leaving them to fail, would delete three assertions about the fallback path
rather than test it.

## D5. What the change does not claim

It changes no verdict, label, rank, reason or refusal, and it does not make the pre-screen cheap: with the reads gone,
the 148 s that remains is the citation classifier and the branch reads per candidate, which is the next measurement
and not this change's. It also does not make `absentCitation` a function of the commit (#1740).
