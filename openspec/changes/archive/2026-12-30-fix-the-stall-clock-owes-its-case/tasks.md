# Tasks — the stall clock owes its case

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`, one added requirement). Route:
`guidelines/Backlog.md`, section 7b. Gate: `bash tools/loop/tests/loop-selftest.sh` (offline) — no compiled file changes.

- [x] `child_stall_idle <now> <stream mtime> <last progress>` reads the two clocks and answers the seconds the child has
      produced nothing
- [x] the wait loop reads that reader instead of comparing the clocks in place
- [x] the case `child#ASleepDoesNotRefreshTheStallClock` is added, declared in `loop_shell_cases` and armed in
      `tools/loop/tests/loop-case-index.sh`
- [x] the case reads the tree's own recorded bound (`LOOP_CHILD_STALL_MAX_SECONDS`), not a number it chose
- [x] the case asserts both arms: a sleep-shaped call leaves the child idle for the bound, and a call that changes the
      worktree leaves it running
- [x] the mutation record `1844.1` restores the pre-fix arithmetic and expects the case to fail
- [x] red on the pre-fix arithmetic (`evidence/red-on-HEAD.log`), green after the fix (`evidence/green-after-fix.log`)
- [x] `bash tools/loop/tests/loop-selftest.sh --group child` green, and `--case child#ASleepDoesNotRefreshTheStallClock`
      green on its own; `driver#everyCaseDeclaresTheFilesItCanReach` green
- [x] the delta adds the requirement and its scenario, and `tools/feature-list/specs.json` already classifies
      `agent-issue-loop` (`build-tooling`, not user-visible)

## The repairs this diff owes, because the gate's own checks refused them

- [x] `tools/case-harnesses.json` claims the group `child` in the loop suite's row — the group the case belongs to
- [x] the two shipped `**Case**:` lines that named the case #1826 renamed
(`openspec/specs/agent-issue-loop/spec.md:214` and `openspec/specs/agent-issue-loop/spec.md:3068`) name the case
      that exists now
- [x] `tools/feature-list/specs.json` classifies `route-poi-label`, the capability the open change
      `the-passed-place-becomes-a-map-label` introduces and had left unclassified
- [x] `tools/gate-coverage-allow.txt` names the paths the census refused: the scratch output two earlier items
      committed, and six tools no glob of this profile reaches
- [x] the mutation record `892.1`, whose expression named `run.sh`'s old bound, is repaired against the current one
- [x] `tools/loop/events.tsv` declares `child_stall_idle` a composer: the reader hands its number back to a caller, and
      `driver#everyPrintOnlySiteIsConverted` refused the line until a `# composers` row named it (issue #1844's rework
      round, whose gate found it)
