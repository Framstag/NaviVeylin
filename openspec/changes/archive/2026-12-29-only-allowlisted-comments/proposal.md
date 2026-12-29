# Proposal — only allowlisted comments influence the tooling

## Why

**Root cause.** The author allowlist was checked for an issue's author and its own identity, while every comment read
took the whole public thread. A comment by anyone on an `agent/eligible` item could therefore supply a decision, a
branch answer, an auto-answer sheet, a shaping verdict, a duplicate marker, a parking marker or a sensor measurement
before any allowlisted author spoke, and the work package carried that text into the child's prompt.

**Evidence against HEAD.** `tools/issues/lib.sh`, `decisions.sh`, `shaping.sh`, `duplicates.sh`, `resolve-stale.sh`,
`answer.sh`, `tools/loop/lib.sh`, `tools/loop/run.sh`, `tools/sensors/lib.sh` and
`tools/issues/core/WorkPackage.java` read `.comments` without filtering by `author.login`. The new cases
`WorkPackage#unlistedCommentIsNotReadAsADecision`, `decisions#anUnlistedCommentIsIgnored`,
`shaping#anUnlistedCommentIsIgnored`, `duplicates#anUnlistedDuplicateMarkerIsIgnored`,
`answer#anUnlistedCommentDoesNotChangeTheQuestion`, `resolver#anUnlistedParkingMarkerIsIgnored`,
`prompt#anUnlistedAuthorsCommentNeverReachesThePackage`,
`prescreen#anUnlistedAnswerDoesNotReworkTheBranch` and `report#anUnlistedCommentIsIgnored` exercise the dropped
comment.

**Owning capability.** `openspec/specs/issue-backlog/spec.md` — the author allowlist requirement.

**The single fix.** Filter every issue comment read through the profile's `allowedAuthors` before a script, queue,
state transition, sensor reading or work package consumes it.

## Impact

Affected files: `tools/issues/lib.sh`, `answer.sh`, `decisions.sh`, `shaping.sh`, `duplicates.sh`, `resolve-stale.sh`,
`core/WorkPackage.java`, `tools/loop/lib.sh`, `tools/loop/run.sh`, `tools/sensors/lib.sh`, and their cases and
fixtures. Additive to the tracker contract; rollback is reverting the commit.
