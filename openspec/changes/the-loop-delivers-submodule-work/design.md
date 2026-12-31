# Design — the loop delivers submodule work

## Open decisions

none

## Context

- `tools/loop/prescreen.sh:288-305` refuses an item whose title/body carries a line prefix `The fix lands in the
  submodule`; `:1146-1158` sets `needs-decision` with a reason naming the module path. The shipped requirement
  "The pre-screen refuses only a fix stated to land in the submodule" (`agent-issue-loop`) is the only spec that
  forbids the loop's submodule work.
- `tools/loop/worktree.sh` commits only the superproject: `cmd_end_item` and `cmd_commit_interrupted` `git add -A`
  inside the worktree, and the module clone sits detached at the gitlink (`submodule update --checkout` in
  `sync_submodule`). `cmd_check_module_pin` refuses a base whose gitlink is a commit the module's origin cannot
  provide.
- `tools/loop/leftovers.sh` `park_dirty_submodules` parks a dirty module's patch beside the kept item and restores
  the pin; `submodule_only_dirt`/`place_submodule_pin` repair pin-only dirt. Neither may discard an item's
  genuine module commit.
- `tools/loop/leftovers.sh` `open_pull_request` is the loop's one forge create call, and `close-arm.sh`
  `forge_merge_asked` is its one merge ask — both act on the parent repository.
- Submodule facts: origin is `Framstag/libosmscout`; `naviveylin-local` is pushed there
  (`68281a687` at analysis time, 164 commits ahead of `master`) and has standing open PR #1854
  (`naviveylin-local → master`); focused upstream fixes live on topic branches cut from `master`
  (e.g. #1946→#1947→#1948).
- `write_review_diff` (`tools/loop/evidence.sh:538-552`) runs `git diff <base>..HEAD` in the superproject only;
  a submodule change appears there as one `Subproject commit` line. `LOOP_GATE_COMPILED_PATTERNS` matches
  `*/src/*`, which does not match the gitlink path `app/src/main/cpp/libosmscout`, so a submodule-only delta
  currently owes no compiled step.

## Decisions

### D1 — Delivery goes through the run's existing commit point, not a worker commit

Alternatives:
- **(a) Let the worker commit inside the submodule**: breaks the loop's rule that the worker commits and stages
  nothing (a child that commits is refused by the prompt and its tool policy), and leaves interrupted/continued
  items with unattributed commits the adoption path cannot classify.
- **(b) Extend `worktree.sh end-item` and `commit-interrupted`**: the run owns both the module commit and the
  parent commit in one place, with `loop_commit_identity` (noreply email, so GitHub accepts the push).

Chosen (b). Before the parent `git add -A`, the run checks out the configured module branch
(`LOOP_SUBMODULE_BRANCH="naviveylin-local"`) in the worktree's module clone at the pin when it is not already
there, commits tracked and untracked module changes with `fix: <slug> (#<issue>)`, and leaves the parent commit to
record the bumped gitlink. `park_dirty_submodules` runs only when no item owns the dirt; an item's module commit is
detected from the module branch state and kept. Risk: a dirty module left by an interrupted worker that is not on
the branch — mitigated by committing it first on the branch as `commit-interrupted` already does for the parent.

### D2 — The module branch is pushed fast-forward, rebased onto the remote tip when it moved

Alternatives:
- **(a) Push with force/lease**: contradicts `guidelines/DesignNative.md` §5 ("one session owns the submodule and
  its pushes"; never rewrite `naviveylin-local`) and could drop a parallel session's commit.
- **(b) Refuse the delivery when `origin/naviveylin-local` moved**: blocks every item whenever any session pushed
  the shared branch since the base, which is normal for this branch.
- **(c) Rebase the item's module commit onto `origin/naviveylin-local` and push fast-forward** (chosen): the
  module commit is replayed on the current tip, the parent gitlink is bumped to the rebased commit, and the push
  is a plain fast-forward. The remote branch is never rewritten.

Chosen (c). If git refuses the fetch or the push, the item is refused with the git error recorded (no force).

### D3 — The focused upstream request is a topic branch cut from `master`

Alternatives:
- **(a) Push `naviveylin-local` only**: updates standing PR #1854, but 164 local commits ride along and an upstream
  reviewer cannot grade one fix; the loop's standing permission is "make PRs to libosmscout".
- **(b) Open a PR from `naviveylin-local` to `master`**: PR #1854 already exists for that head/base, so the forge
  refuses a second one, and the diff carries the whole fork.
- **(c) Cut a fresh branch from `origin/master` and cherry-pick the item's module commit(s)** (chosen): one focused
  diff, a new PR per item, and `naviveylin-local` still carries the pushed commit feeding PR #1854.

Chosen (c). Branch name `loop/issue-<issue>-<slug>` (one branch per item, pushed to the module origin); the request
is opened with base `LOOP_SUBMODULE_UPSTREAM_BASE="master"`; the number and URL are written to the item's record
(new `submoduleRequest` fields) and emitted as an event. Never a merge call on it: `close-arm.sh` merges only the
parent request number (`pr_number`), and a case asserts no merge is asked for the module request.

### D4 — Parent lands immediately; a refused upstream request does not block it

Alternatives:
- **(a) Wait for a human to merge the libosmscout PR**: the loop cannot merge and no run would be able to advance
  the item; the item would sit blocked on a person forever.
- **(b) Land the parent on the pushed `naviveylin-local` commit, record the open PR, never merge it** (chosen): the
  parent gitlink names a commit origin holds (`check-module-pin` already enforces reachability), the parent flow
  (publish, PR, close arm, landing record) is unchanged, and the open upstream PR is a recorded side effect.
- **(c) Refuse the item when the focused PR cannot be made** (cherry-pick conflict, push or forge refusal): throws
  away a buildable, tested parent fix for an upstream plumbing failure.

Chosen (b) with (c) rejected; the item record's `submoduleRequest` fields carry the refusal and its cause when the
topic branch, cherry-pick, push or create is refused.

### D5 — Review and gate cover the submodule change

Alternatives:
- **(a) Leave the review diff as `Subproject commit <sha>`**: the reviewer cannot grade the module change and can
  only report it unread.
- **(b) Append the module diff to the review diff file** (chosen): `write_review_diff` adds a clearly labelled
  section `git -C <module> diff <base-pin>..<module-head>`; `loop_change_identity` includes the module's diff so
  the gate record's `diff=` digest and the review identity agree. For a correction round the module diff is taken
  from the refused round's module head.
- **(c) Hand the reviewer a separate file and a new prompt placeholder**: changes the reviewer prompt contract and
  splits the reading surface; rejected.

Chosen (b). For the gate, add the module path to `LOOP_GATE_COMPILED_PATTERNS` (`*/src/*` does not match the
gitlink path) so a submodule-only delta owes the compiled step; the native build already runs over the module
working tree. Risk: an oversized module diff is bounded by the existing `LOOP_REVIEW_INPUT_MAX_BYTES` cut.

### D6 — Configuration lives in `loop.conf`, never in engine scripts

Alternatives:
- **(a) Hard-code `naviveylin-local` / `master` in `leftovers.sh`**: refused by `tools/check-portability.sh`,
  which forbids project values in engine files.
- **(b) New `loop.conf` keys read via `loop_conf_value`** (chosen):
  `LOOP_SUBMODULE_BRANCH="naviveylin-local"`, `LOOP_SUBMODULE_UPSTREAM_BASE="master"`, beside the existing
  `LOOP_SUBMODULE_PATH`. An empty value means a project without a module branch/upstream base (no commit/push/PR
  for that project).

Chosen (b). No new threading model: the work runs in the existing `run.sh` item phases on the host shell, no
Android dispatcher, no native call; the commit identity is the existing `loop_commit_identity`.

### D7 — The old parked items are re-queued by the owner's tooling, not by the loop

The two parked items (#30, #1824) carry `agent/needs-decision` + `status/on-hold` written by the old pre-screen
rule. The change's tasks record the one-time label repair through the tracker tooling; the loop neither relabels
nor re-opens an item on its own. Risk: an item left parked until the repair is run — mitigated by naming it as a
delivery step of the change.

## Files and modules

- `tools/loop/prescreen.sh`, `tools/loop/worktree.sh`, `tools/loop/leftovers.sh`, `tools/loop/run.sh`,
  `tools/loop/close-arm.sh`, `tools/loop/evidence.sh`, `tools/loop/lib.sh`, `tools/loop/loop.conf`
- `tools/loop/layout.tsv`, `tools/loop/shared.tsv`, `tools/loop/events.tsv`
- `tools/loop/tests/loop-cases.sh`, `tools/loop/tests/cases/*`, `tools/loop/tests/loop-mutations.sh`,
  `tools/loop/tests/fixtures/scenarios/submodule/*`
- `.pi/skills/create-issue/SKILL.md`; `guidelines/Backlog.md` §7; `guidelines/DesignNative.md` §5

## Verification

- Shell suite: `bash tools/loop/tests/loop-selftest.sh --from-git {base} --tier fast` (or the named cases),
  `bash tools/loop/tests/loop-mutations.sh --check`, `bash tools/check-portability.sh`,
  `tools/loop-selftest.sh --list` case count.
- New cases: `prescreen#aSubmoduleFixIsQueuedWork`, `worktree#aSubmoduleChangeIsCommittedAndPinned`,
  `worktree#aSubmoduleCommitIsRebasedOntoTheRemoteBranch`,
  `run#aSubmoduleFixOpensAFocusedUpstreamRequest`, `land#theSubmoduleRequestIsNeverMerged`,
  `run#aRefusedSubmoduleRequestStillLandsTheParent`, `evidence#theReviewDiffCarriesASubmoduleChange`,
  `gate#aSubmoduleDeltaOwesTheCompiledStep`.
- Each new invariant gets a revert-check: mutate the rule, confirm the named case fails, restore, forced green.
- No Android compiled file is touched by this change: the structural checks above are the verification
  (`guidelines/Build.md` §2, the scope block). The native build path is exercised only by the cases that run the
  loop's fake-submodule fixture; no on-device check applies.
- Docs: `bash tools/check-doc-routes.sh`, `bash tools/check-rule-routes.sh`,
  `bash tools/check-openspec-hygiene.sh`, `openspec validate the-loop-delivers-submodule-work --strict`.
