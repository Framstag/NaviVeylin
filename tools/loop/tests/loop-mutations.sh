#!/usr/bin/env bash
# loop-mutations.sh — the mutation harness for a **shell gate**: one mutation per invariant, the named case
# must go red, restore, the case must go green again.
#
# `.pi/skills/revert-check` owns the rule (*one mutation per check*, a mutation that lands, a failure for the
# right reason, an exact restore, a green re-run); this file is the mechanical form of it for the loop, whose
# gate is `tools/loop/tests/loop-selftest.sh` rather than Gradle — so there is no cache to force and no XML to quote, and
# the two things that go wrong are the same two: **the mutation did not land** (a pattern that no longer
# matches the line) and **the case did not notice** (an assertion adjacent to the invariant). Both are
# reported as failures of this harness, never as a pass.
#
# It restores every file it touches, restores the current one even when it is killed (EXIT trap), and refuses to
# restore from a backup that did not land: the backups live under the project's own `.pi/tmp` unless `TMPDIR`
# says otherwise, because a full `/tmp` (a tmpfs on the measured host) once emptied six engine files — measured
# 2026-10-21, issue #234.
#
# **The bound.** Each record names the file it mutates (`label@fifo@file@case@desc@exprs`), so a change can run
# the records whose file it touched instead of paying the whole set (issue #235: 81 records × two case runs is a
# 21-minute pass): `--files <path> ...` names the files, and `--from-git <base>` derives them from the diff
# against that base plus the working tree's own state, the two sources `tools/loop/gate.sh` reads for "the paths
# the change touches". A filtered run states its selection against the declared set (`selected 7 of 81
# records`), `--list` applies the same filter, and a filter that names no record exits 2 — the harness must never
# pass by doing nothing. Run the file set of a change while iterating, and the full set before a change that owns
# `tools/loop/**` is archived.
#
# **The check.** A record quotes one line, and a line changes. `--check` applies every selected record's
# expressions to a copy of the file the record names and reports each record that no longer changes it — no case
# runs and nothing in the tree is mutated, so it is cheap enough for the project's gate, which owes it for a path
# under `tools/loop/**` (issue #264: `9.9` and `12.2` had quoted `run.sh`'s child-start line as it was before it
# carried the child's own completion record, and both reported `MUTATION-DID-NOT-APPLY` until the next hand-run
# set — two invariants asserted by nothing in the meantime).
#
# Exit: 0 every selected mutation went red and its restore went green, or every selected record applies to the
#       file it names (`--check`); 1 a mutation did not apply, was not noticed, its restore stayed red, or a record
#       is stale (`--check`); 2 usage, a missing prerequisite, a filter that names no record, or a backup/restore
#       that could not be taken safely (nothing is mutated in that case).
#
# **What a pass costs, and where it goes.** A record is one red run of its case and one green run of the same case,
# and the second half of that is what a pass now spends less of (issue #1146's measurement: the greens are half the
# runs and none of them ever sees a mutated tree). The green runs are therefore **deferred to the end of the pass**
# and run **once per distinct case** — two records that name one case are answered by one run, because every restore
# is proven byte-exactly by `restore_file` before the queue is handed on — and in a pool of `--green-jobs` (default
# 4) single-case invocations, the one suite shape that holds no repository lock (`--case` with one name). Every
# record still prints its own `restore … green again` line, and `[<ms> ms]` beside a result is the red run and its
# restore; the pass ends in the figures it spent.
#
# Usage: tools/loop/tests/loop-mutations.sh [--list] [--check] [--only <labels>] [--files <path> ...] [--from-git <base>]
#                                [--engine <dir>] [--out <file>] [--timeout <seconds>] [--green-jobs <n>]
#                                [--probe no-apply|stays-green|empty-backup]
set -uo pipefail

root=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel 2>/dev/null) || root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)

list_only=0
check=0
# One run's ceiling, in seconds (issue #1324). `case_timeout` bounds a *case*; nothing bounded the set, and the natural
# call for a `tools/loop` item — `--files <two engine files>` — is an hour by construction: measured 2026-12-12, 57 minutes
# inside one `ctx_shell` call on #1317, 135 of 555 records done. A selection projected past this ceiling is refused before
# anything is applied, and a run that reaches it mid-way stops and names what it did not reach: both are refusals (exit 3),
# never a green that ran half a set.
budget=""
only=""
# The file set, kept space-padded (` path path `) so a membership test is one `case` and no array expansion runs
# under `set -u`. A record's file is a repository-relative path, so the filter compares paths, never basenames.
files=" "
from_git=""
engine="$root/tools/loop"
out=""
case_timeout=240
# The pool the deferred green runs use: a single-case suite invocation holds no repository lock, and four is the shape
# the suite's own pool keeps below the host's cores (a wider pool thrashes, issue #1145).
green_jobs=4
probe=""
while [ $# -gt 0 ]; do
  case "$1" in
    --list) list_only=1; shift ;;
    --check) check=1; shift ;;
    --only) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; only="${2:-}"; shift 2 ;;
    # Repeatable, and space-separated inside one value, so a caller can pass either shape without a rule.
    --files) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }
      for _wanted in ${2:-}; do files="$files$_wanted "; done; shift 2 ;;
    --from-git) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; from_git="${2:-}"; shift 2 ;;
    --engine) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; engine="${2:-}"; shift 2 ;;
    --out) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; out="${2:-}"; shift 2 ;;
    --budget) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0")" "$1" >&2; exit 2; }
              budget="$2"; shift 2 ;;
    --timeout) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; case_timeout="${2:-}"; shift 2 ;;
    --probe) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; probe="${2:-}"; shift 2 ;;
    --green-jobs) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; green_jobs="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,32p' "$0"; exit 0 ;;
    *) echo "loop-mutations: unknown argument $1" >&2; exit 2 ;;
  esac
done

for tool in bash jq git java javac sed; do
  command -v "$tool" >/dev/null 2>&1 || { echo "loop-mutations: $tool is required" >&2; exit 2; }
done
[ -d "$engine" ] || { echo "loop-mutations: no engine directory at $engine" >&2; exit 2; }
# A pool of zero would run no green at all and report every restore as failed, and a value that is not a number would
# be read as one — both are refused before anything is selected.
case "$green_jobs" in ''|*[!0-9]*)
  printf 'loop-mutations: --green-jobs takes a positive integer, got %s\n' "$green_jobs" >&2; exit 2 ;;
esac
[ "$green_jobs" -gt 0 ] || { printf 'loop-mutations: --green-jobs takes a positive integer, got %s\n' "$green_jobs" >&2; exit 2; }
# The two prerequisites below are what *running a case* needs, and `--check` runs none: it applies patterns to
# copies of the files the records name, so it needs the engine and nothing else — which is what lets a caller
# point it at a bare copy of the set.
if [ "$check" -eq 0 ]; then
# The engine reads two files outside its own directory as siblings — `issues` (which `lib.sh` resolves) and the
# gate-log reader a red tally is attributed through (`tools/gate-attribute.sh`, issue #853) — so a copy must keep
# that layout: `--engine <dir>` wants `<dir>` to be the copied `loop` directory, with both beside it.
for sibling in issues/lib.sh gate-attribute.sh; do
  [ -e "$engine/../$sibling" ] || {
    echo "loop-mutations: --engine $engine has no sibling $sibling — copy the layout, not just tools/loop" >&2
    exit 2
  }
done
[ -f "$root/tools/loop/tests/loop-selftest.sh" ] || { echo "loop-mutations: the gate tools/loop/tests/loop-selftest.sh is missing" >&2; exit 2; }
fi

# The mutations. Fields are `@`-separated (no sed expression below contains one), and one record's sed
# expressions are separated by `;;`:
#
#   label @ fifo @ file @ case @ what it removes @ sed expression(s)
#
# `fifo` is `-` for a mutation that needs no blocked child; where it is a name, the harness creates a fifo and
# releases each child a moment after it starts, so the wrapper has a window in which to write (mutation 9.3).
MUTATIONS=(
  '9.1@-@tools/loop/state-run.sh@state#secondRunRefusesWithExit5@the lock that keeps one run per repository@s|^  if ! mkdir "$LOCK_FILE" 2>/dev/null; then|  if false; then|'
  '9.2@-@tools/loop/worktree.sh@worktree#refusesWhenMainAdvanced@the stale-base refusal@s|^  if \[ "$current" != "$base" \]; then|  if false; then|'
  '9.3@writes@tools/loop/child.sh@labels#writesOnlyBetweenChildren@one writer per tree: the child runs while the wrapper writes state@s|^  run_child "$item_dir/worker-prompt.md" "$worker_report"$|  ( cd "$worktree" \&\& $LOOP_AGENT_CMD "$item_dir/worker-prompt.md" ) > "$worker_report" 2>\&1 \&\n  worker_pid=$!\n  ( while kill -0 "$worker_pid" 2>/dev/null; do bash "$LOOP_DIR/state.sh" step A --name during-child --status running >/dev/null 2>\&1; sleep 0.02; done ) \&\n  wait "$worker_pid"|'
  '9.4@-@tools/loop/run.sh@labels#trapRemovesInProgressOnSignal@the signal trap that removes the in-progress label@s|^      loop_labels unpick "$in_progress" >&2 \|\| true$|      : # the mutation keeps the in-progress label|'
  '9.5@-@tools/loop/run.sh@run#childClaimWithoutCommitIsACut@the run verifying instead of trusting the child@s|^  elif \[ "\$last_exit" -ne 0 \]; then|  elif false; then|;;s|^  elif \[ "\$verdict_claim" = "skipped" \]; then|  elif false; then|;;s|^  elif \[ "\$head_now" = "\$base" \]; then|  elif false; then|;;s|^  elif \[ -z "\$change" \]; then|  elif false; then|;;s|^  elif \[ -n "\$LOOP_GATE_CMD" \] && \[ -n "\$gate_claim" \] && \[ "\$gate_found" -eq 0 \]; then|  elif false; then|;;s|^  elif \[ "\$cited_evidence" -eq 1 \] && \[ "\$carried" -eq 0 \]; then|  elif false; then|'
  '9.6@-@tools/loop/run.sh@run#decisionCapRefusesToStart@the decision cap that stops a run@s|^if \[ "${open_decisions:-0}" -ge "$max_decisions" \]; then|if false; then|'
  '9.7@-@tools/loop/close-arm.sh@run#mayCloseNoLeavesTheIssueOpen@the closure opt-out@s|^    if \[ "$may_close" = "no" \]; then close_args+=(--no-close); fi$|    : # the mutation closes anyway|'
  '9.8@-@tools/loop/worktree.sh@worktree#oneBranchPerItemOffTheBase@one branch per item@s|switch -c "$branch" "$base"|switch -c "fix/loop-branch" "$base"|'
  # Records 9.9 and 12.2 (the second one below, in the 12.x block) anchor on the *head* of `run_child`'s
  # child-start line — the command and its directory — and not on its tail: the tail gained the child's own
  # completion record (`.status`, issue #227), and a record that quotes the whole line is orphaned by the next
  # edit to any part of it (issue #264).
  '9.9@-@tools/loop/child.sh@state#agentCommandIsTheOnlyIndirection@the single agent-command indirection@s|^  ( cd "$LOOP_ROOT" \&\& $child_cmd "$1"; printf|  ( cd "$LOOP_ROOT" \&\& pi --print "$1"; printf|'
  '9.10@-@tools/loop/review-arm.sh@run#reviewerWriteInvalidatesTheRound@the reviewer read-only comparison@s|^    if \[ "$read_only" = "on" \] && \[ "$before" != "$after" \]; then|    if false; then|'
  '9.11@-@tools/loop/prompts/worker.md@state#projectKeysAreReadFromLoopConf@the project facts living in loop.conf@s|{{WORKER_SKILLS}}|openspec-propose openspec-apply-change build-app run-tests revert-check|'
  # 9.12 is issue #787's invariant: the cap's refusal written as the run's own stop reason. The record removes the
  # `stop_run` call and leaves the arm's console text in place, so the case fails on the reason it reads out of
  # `run.stop` — not on the refusal firing, which 9.6 owns.
  '9.12@-@tools/loop/run.sh@run#theDecisionCapRecordsItsStopReason@the cap'"'"'s refusal written as the run'"'"'s stop reason@s|^  stop_run "the decision cap refuses the start: |  : "the decision cap refuses the start: |'
  # 9.13 is issue #755's invariant: the signal the trap took written as the run's own stop. The record removes only the
  # `loop_state stop` write, so the HUP case fails on the reason it reads out of `run.stop` and not on the trap, the
  # label or the lock, which the case asserts around it.
  '9.13@-@tools/loop/run.sh@run#aHupEndedRunRecordsItsStopAndUnpicksItsItem@the run recording the signal it took as its own stop (issue #755)@s|^    loop_state stop "interrupted by SIG\${signal_taken}" >&2 \|\| true$|    : # the mutation records no signal|'
  '12.1@-@tools/loop/worktree.sh@run#commitsWithoutAnAmbientIdentity@the commit is attributed to the run'"'"'s own identity@s|-c user.name="\$who_name" -c user.email="\$who_email" ||'
  '12.2@-@tools/loop/child.sh@run#childStartsInTheProjectRoot@the child started in the project, where the project'"'"'s own policy is resolved@s|^  ( cd "$LOOP_ROOT" \&\& $child_cmd "$1"; printf|  ( cd "$worktree" \&\& $child_cmd "$1"; printf|'
  '12.3@-@tools/loop/child.sh@run#childWriteOutsideTheWorktreeIsNoted@the run recording a child write left outside the worktree@s|^    outside_write_line "$before" "$after" >> "$2"$|    : # the mutation carries the write instead|'
  # 1125.1 is issue #1125's invariant: the round takes back the difference it wrote, and the *next item of the same run*
  # starts on the tree it was handed rather than meeting the start-time refusal (#1098's round 1). The record removes
  # only the restore call, so the case fails on the second item never starting and not on the recording of the write.
  '1125.1@-@tools/loop/child.sh@run#theRoundAfterAWriteStarts@the round handing the next item of its run the tree it was given, by taking back the difference it wrote (issue #1125)@s|^    restore_project_difference "$2" "$before" "$after" "$outside_write_patch" \|\| true$|    : # the mutation leaves the difference standing|'
  # 1126.1 is issue #1126's record for the arm 1125.1 does not name: the same restore call, with the case that reads
  # the tree the round made its difference in. The record removes the call, so the case fails on the paths still
  # standing in the project's own tree and on the `LOOP-OUTSIDE-WRITE-RESTORED:` line it owes — not on the recording
  # 12.3 owns, and not on the second item 1125.1 reaches.
  '1126.1@-@tools/loop/child.sh@run#childWriteOutsideTheWorktreeIsNoted@the round taking back the difference it recorded, so the tree the next child reads is the one it was handed (issue #1126)@s|^    restore_project_difference "$2" "$before" "$after" "$outside_write_patch" \|\| true$|    : # the mutation leaves the difference standing|'
  '12.4@-@tools/loop/run.sh@run#strictOutsideWriteDiscardsTheReviewRound@the round discarded on a difference the run can place or was told to judge@s|^      if outside_write_decides; then$|      if false; then|'
  '12.9@-@tools/loop/run.sh@run#strictOutsideWriteBlocksTheItem@the strict run turning the difference into a verdict about the item@s|^  elif outside_write_decides; then$|  elif false; then|'
  '12.10@-@tools/loop/child.sh@run#aWriterTheRunCanPlaceBlocksTheItem@the reading taken while the child runs, which is what ties a write to it@s|^          outside_write_seen "$before" "$now" "$child" "$hb_pid" > "$2.outside-write" 2>/dev/null \|\| true$|          : # the mutation takes no reading while the child runs|'
  # 12.11 is issue #288's second half: without it, the run's own child chain — started in the project by
  # `run_child`, so it stands there for the whole item — marks every difference in that tree, and a peer's write
  # decides an item whose work was never touched. Its pair 12.12 (`for pid in $(loop_tree_pids …)` replaced by the
  # host-wide sweep) was **removed** by issue #673: `run#aWriterTheRunCanPlaceBlocksTheItem` is the only case that
  # could notice it, and it no longer can — that sweep is a `readlink` for every process on the host (~1 s where #288
  # measured it) and the case's writer stands 10 s beside an 8 s write, so the sweep finds the same writer the child's
  # own tree does. Measured 2026-10-26 on the repaired tree, with the record restored verbatim for the one run:
  # `GREEN 12.12 … the case did not notice the mutation` (`evidence/mutation-12.12.log` of the archived change). A
  # record a case cannot notice is not evidence (the rule this file's `13.x` records follow). The ordering stays in
  # `run.sh` and its reason stays in `guidelines/Backlog.md` §7; what it lost is a case, not the behaviour.
  '12.11@-@tools/loop/evidence.sh@run#aPeerWriteWhileAChildStandsDoesNotDecideTheItem@the child chain the run itself started in the project not being a writer@s|^    pid_left_the_worktree "$pid" "$in_worktree" \|\| continue$|    : # the mutation marks every process of the tree that stands in the project|'
  # 12.13 is the run's own prerequisite (issue #703): without it a host whose `pgrep` is absent records every
  # difference in the project's own tree and places none, and the item keeps the outcome its work earned while the
  # deciding half of the rule was never enforced — the suite refuses such a host, a hand-started run does not.
  '12.13@-@tools/loop/run.sh@run#aHostWithoutThePlacementReadingIsRefused@the run refusing a host whose placement reading cannot answer@s|^if ! command -v pgrep >/dev/null 2>&1; then$|if false; then|'
  '12.5@-@tools/loop/worktree.sh@worktree#reusesABranchThatCarriesNoWorkOfItsOwn@the reuse of a branch that carries nothing of its own@s|^    if \[ -z "\$carried" \] \|\| \[ "\$state" = "landed" \]; then$|    if false; then|'
  '12.6@-@tools/loop/worktree.sh@worktree#refusesABranchCarryingAPreviousAttempt@the refusal of a branch that carries an archived change of its own@s|^    if \[ -z "\$carried" \] \|\| \[ "\$state" = "landed" \]; then$|    if true; then|'
  '12.7@-@tools/loop/worktree.sh@worktree#setsAsideABlockedAttemptAndStartsFresh@the blocked attempt branch renamed aside so the item is worked@s|^    elif \[ "\$state" = "unfinished" \] \|\| \[ "\$state" = "interrupted" \] \|\| \[ "\$state" = "rework-cut" \]; then$|    elif false; then|'
  '13.1@-@tools/loop/prescreen.sh@prescreen#aFinishedAttemptBranchIsADecision@the pre-screen asking git for a previous attempt on the item branch prefix@s|^  while IFS= read -r branch; do$|  while false; do|'
  '13.2@-@tools/loop/run.sh@run#leftoverBranchIsRecordedNotDropped@the pre-screen verdicts that need a decision being escalated by the run@s|^  \[ -n "$decision_agent" \] \|\| return 0$|  return 0|'
  '13.3@-@tools/loop/run.sh@run#dirtyKeptWorktreeIsCommittedOnTheItemsBranch@the start-time pre-flight on a kept worktree a previous run left dirty@s|^if \[ -d "$worktree" \] && worktree_is_dirty; then$|if false; then|'
  '13.5@-@tools/loop/leftovers.sh@run#resetWorktreeDiscardsWhatItNames@the start-time repair discarding what it named@s|^  git -C "$worktree" reset -q --hard \|\| loop_die "run: could not reset the kept worktree"$|  : # the mutation discards no tracked change|;;s|^  git -C "$worktree" clean -qfd \|\| loop_die "run: could not clean the kept worktree"$|  : # the mutation discards no untracked file|'
  '13.8@-@tools/loop/leftovers.sh@run#resetWorktreeSyncsTheSubmoduleTheResetCannotDiscard@the repair syncing the submodule its own verbs cannot reach@s|^  if \[ -n "\$(loop_conf_value LOOP_SUBMODULE_PATH)" \] && \[ -f "\$worktree/.gitmodules" \]; then$|  if false; then|'
  '13.9@-@tools/loop/leftovers.sh@run#resetWorktreeNamesTheDirtItCannotDiscard@the repair naming what it could not discard instead of announcing a clean tree@s|^  if \[ -n "\$reset_after" \]; then$|  if false; then|'
  # 13.10 is the one distinction the mid-run refusal cannot read from the tree (issue #664): dirt this run ended
  # itself is already written to the item's patch, so that tree may be discarded and the start retried — the dirt
  # of another item is not, and still stops the run (`run#aDirtyStartNamesTheItemWhoseWorkTheTreeHolds`).
  '13.10@-@tools/loop/worktree-arm.sh@run#theStartAfterTheRunsOwnEndedChildIsNotRefused@the run discarding the dirt its own ended child left, the record being in place@s|^        if recorded_leftovers_of .*$|        if false; then|'
  # 1772.1 is the skip of an item whose change the base already carries (issue #1772): with the arm dead the refusal
  # falls to the catch-all and the run stops, the shape that ended two runs on #1358's `the-factory-measures-itself`.
  '1772.1@-@tools/loop/worktree.sh@run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree@the base-carries arm stops short-circuiting, so the working tree%ss copy is written over the change the base already holds (issue #1873)@s|^  if gitw cat-file -e "HEAD:\$rel" 2>/dev/null; then$|  if false; then|'
  # 1844.1 — the stall clock reads the worktree as well as the stream (issue #1844). A worker's poll is `sleep 600;
  # tail …`: one call every ten minutes, each writing the stream inside the recorded window, so a clock that reads only
  # the stream's mtime never reaches its bound however long the poll runs — measured 2026-12-30 on #1790, whose event
  # stream ends on that call repeated, cut at the wall-clock cap instead of by the guard meant to end a poller in
  # minutes. The mutation drops the progress clock — the arithmetic before the fix — so the child the guard was meant
  # to end is read as working, and the case that names the invariant goes red.
  '1844.1@-@tools/loop/child.sh@child#ASleepDoesNotRefreshTheStallClock@the stall clock reading the worktree, so a sleep-shaped call does not refresh it (issue #1844)@s|^  if \[ -n "\$progress_at" \]; then$|  if false; then|'
  # 13.16 and 13.17 are the same repair one condition wider (measured 2026-11-10): an item this run **recorded** is not
  # "another item's" work, so its leftovers are written to its patch and discarded and the start is retried. The
  # predicate is a reading of the run's own state, and the record is the patch written before anything is thrown away;
  # `run#aRecordedItemsLeftoversAreKeptAndTheStartGoesOn` is red on each alone — 271.1 leaves the tree dirty (the run
  # stops as it did until this change), 271.2 writes no record and the run stops over it instead of discarding.
  '271.1@-@tools/loop/leftovers.sh@run#aRecordedItemsLeftoversAreKeptAndTheStartGoesOn@the item this run recorded read out of its own state, so that item leftovers stop the run again — the 262 minutes of 2026-11-10T08:19:24Z@s|^  \[ "\$(jq -r --argjson i .*$|  [ 1 -eq 2 ]|'
  '271.2@-@tools/loop/leftovers.sh@run#aRecordedItemsLeftoversAreKeptAndTheStartGoesOn@the patch written before the work is discarded, so a tree is cleaned of work nothing records (issue #308)@s|^  keep_leftovers "\$1"$|  : # the mutation writes no record|'
  # 1099.1 is the walk the caller's-tree patch owes its own ignored records (issue #1099): with the directory emptied the
  # patch carries the untracked paths and nothing under `openspec/changes`, and the case fails on that arm alone — the
  # line, the note and the patch's other arms are 12.3's and 12.4's.
  '1099.1@-@tools/loop/leftovers.sh@run#childWriteOutsideTheWorktreeIsNoted@the record directory the caller.s-tree patch walks, so an ignored write under it is carried (issue #1099)@s|^  record_dir="\${LOOP_UNTRACKED_RECORD_DIR:-}"$|  record_dir=""|'
  # 1142.1 is the restore's own result (issue #1142): the `restored` append asked only whether the path was in the
  # difference, so a checkout that could not write — a path under a directory the round made read-only — was printed as
  # put back while the KEPT reading beside it said otherwise. The record puts the unconditional append back, which is the
  # defect's own shape, and the case's RESTORED assertion must redden alone.
  '1142.1@-@tools/loop/leftovers.sh@run#childWriteOutsideTheWorktreeIsNoted@the restore naming only the paths its checkout put back, so a path it could not take back is not printed as restored (issue #1142)@s|^      if git -C "\$LOOP_ROOT" checkout -- "\$p" >/dev/null 2>&1; then restored="\$restored\$p "; fi$|      restored="$restored$p "|'
  # 1126.2 is issue #1126's record for the landing's half of #1098: every path a round took back is gone from the live
  # tree by the time the item lands, so the landing can only read the difference from the item's own record. The
  # record empties that hand-over, so the case fails on a landing that merges over nothing and records nothing.
  '1126.2@-@tools/loop/leftovers.sh@run#mergesOverADifferenceItCannotPlace@the landing handed the paths the item.s rounds took back, since none of them stands in the live tree it merges into (issue #1126)@s|^  landing_write_paths="\${landing_write_paths# \}"$|  landing_write_paths=""|'
  # 13.11 is the reason a retry answered with, which is not the dirt it was retried over (issue #664, round 2): the
  # retry's line was printed and dropped, so a start refused for its branch was recorded as "the worktree is not
  # clean" with an empty list of files, on a tree the run had just cleaned itself.
  # 13.12 is the reused worktree's own module checkout: the switch moves the gitlink, so without it the tree
  # `create` just branched is dirty before any item starts and `start-item` refuses it under no item (issue #309).
  '13.12@-@tools/loop/worktree.sh@worktree#checksOutTheNewPinWhenItReusesTheWorktree@the reused worktree placed on the pin the new base records@s|^    sync_submodule worktree$|    : # the mutation leaves the module on the previous pin|'
  # 13.13 is the sweep's destructive half (issue #239): `prune-landed --apply` runs unattended at the run's end and
  # deletes a ref, so the reading that keeps a branch the base does not carry is what stands between the sweep and
  # a branch that is somebody's only copy of its work. The case's first assertion after the run is the one that
  # fails: the branch that carries work is gone.
  '13.13@-@tools/loop/worktree.sh@run#theEndSweepsTheLandedBranchesItMade@the refusal that keeps a branch the base does not carry@s|^    if ! branch_is_landed "\$branch" "\$base"; then$|    if false; then|'
  # 13.14 is the pin a loop worktree's module cannot fetch (measured 2026-10-28): the module inside a worktree is a clone of
  # its own with the project's URL, so a pin only the root tree's module holds — a bump landed before its submodule
  # branch was pushed — leaves the module on its old pin and the superproject dirty under no item.
  '13.14@-@tools/loop/worktree.sh@worktree#placesAPinOnlyTheRootCheckoutHolds@the pin the module cannot fetch placed from the root checkout@s|^  if fetch_pin_from_root "\$path" "\$(submodule_pin "\$path")" &&$|  if false \&\&|'
  # 13.15 is the same dirt met mid-run (measured 2026-10-28): the module on another pin is not work, so the run places the pin
  # the base records and starts the item, instead of ending under dirt no item owns.
  '13.15@-@tools/loop/run.sh@run#placesTheModuleAndGoesOnWhenTheOnlyDirtIsThePin@the module-only dirt placed and the start retried instead of the run stopped@s|^  elif \[ "\$dry_run" -eq 0 \] && submodule_only_dirt "\$leftovers" && place_submodule_pin; then$|  elif false; then|'
  # 13.16 is the pre-flight that catches the same failure at a run's start (measured 2026-10-28): a base pinning a commit no
  # clone this host reads is refused before the pre-screen is paid for, with the push that publishes it named.
  '13.16@-@tools/loop/worktree.sh@run#aPinNoCloneHoldsIsRefusedBeforeThePrescreen@the pre-flight refusing a base pin no clone this host holds@s|^  \[ -n "\$path" \] && \[ -f "\$LOOP_ROOT/.gitmodules" \] \|\| return 0$|  return 0|'
  # 13.17 is the remote arm's destructive half (issue #763): the sweep now deletes a ref on a shared remote, and the
  # one reading nobody else can make is which head is an open pull request — deleting it closes a review. The case's
  # first assertion after the read-only sweep is the one that fails: the ref the pull request is disappeared.
  '13.17@-@tools/loop/worktree.sh@run#theRemoteSweepKeepsAnOpenPullRequest@the refusal that keeps the head of an open pull request@s|^    case " \$pr_heads " in$|    case "" in|'
    # 13.6 was the lock telling a live run'"'"'s tree from a previous run'"'"'s leftovers. The lock is taken before the
  # kept worktree is read now, so a live run is refused at the lock and never reaches that check; the invariant
  # the record still owns is the refusal itself: a live owner'"'"'s lock is a refusal, not a takeover.
  '13.6@-@tools/loop/state-run.sh@state#secondRunRefusesWithExit5@the refusal of a live owner'"'"'s lock@s|^      exit "\$LOOP_REFUSE"$|      exit 0 # the mutation accepts a live owner'"'"'s lock|'
  '13.7@-@tools/loop/report-arm.sh@worktree#keepsByDefaultAndRemovesOnRequest@the end-of-run form honoured wherever the run ends@s|^  if \[ "$clean_worktree" -eq 1 \]; then$|  if false; then|'
  '12.8@-@tools/loop/run.sh@run#aSkipClearsTheInProgressMark@the skip exit path clearing the in-progress mark@s|^      loop_labels unpick "$issue" >&2 \|\| true   # the exit path clears the mark$|      : # the mutation keeps the mark|'
  '14.1@-@tools/loop/report.sh@report#escalatedSkipNamesTheLabelWritten@the decision list read from the label the escalation recorded, not the verdict@s|(\.escalatedLabel // "") != ""|(.verdict == $d)|'
  '14.2@-@tools/loop/run.sh@report#escalatedSkipNamesTheLabelWritten@the skip escalation recording the label it wrote@s|^          escalated_label="\$decision_label"   # the skip.s own escalation$|          : # the mutation records no escalation|'
  '14.3@-@tools/loop/run.sh@report#failedReviewEscalationIsNamed@the blocked exit path recording the label its escalation wrote@s|^        escalated_label="\$decision_label"   # the block.s own escalation$|        : # the mutation records no escalation|'
  '14.5@-@tools/loop/run.sh@run#blockedItemIsEscalatedWithItsReason@the blocked exit path escalating the reason the run holds@s|^      if loop_labels escalate "\$issue" --reason .*$|      if false; then|;;s|^        --evidence "\$item_dir, branch fix/issue-\$issue-\$slug" >&2; then$|        :|'
  '14.4@-@tools/loop/report.sh@report#aVerdictAloneIsNoEscalation@the list naming only the items this run escalated@s|\.escalatedLabel // ""|.issue|'
  '14.6@-@tools/loop/run.sh@run#aFailedEscalationWriteIsNamed@the blocked exit path recording the write the tracker refused@s|^        label_failures=.*$|        : # the mutation swallows the refused escalation|'
  '14.7@-@tools/loop/run.sh@run#aFailedUnpickIsNamed@the blocked exit path recording the in-progress mark it could not clear@s|^      loop_labels unpick "\$issue" >&2 \|\| label_failures="unpick"$|      loop_labels unpick "\$issue" >&2 \|\| true|'
  '14.8@-@tools/loop/report.sh@run#aFailedEscalationWriteIsNamed@the report naming the item whose label write the tracker refused@s|^  actions\[.*="set #\$issue.*$|  : # the mutation names no unwritten label|'
  '15.1@-@tools/loop/prescreen.sh@prescreen#refusalLeavesATraceInTheTracker@the pre-screen writing its refusal to the tracker instead of only to the run@s|^  if \[ "$write" -eq 1 \] && \[ -n "$refusal_labels" \]; then$|  if false; then|'
  '16.1@-@tools/loop/run.sh@run#stopReasonIsPrintedAndReported@the run recording the stop condition `next` named, on every path that leaves the loop@s|^  loop_state stop "$1" >/dev/null 2>&1 .. true$|  : # the reason is printed and not recorded|'
  '16.2@-@tools/loop/run.sh@run#stopReasonIsPrintedAndReported@the run printing the stop condition it was given@s|^  loop_emit run-end reason="\$1"$|  : # the mutation prints no stop line|'
  '16.3@-@tools/loop/report.sh@run#stopReasonIsPrintedAndReported@the report repeating the recorded stop reason@s|^stop_reason=.*$|stop_reason=""|'
  '17.1@-@tools/loop/prescreen.sh@prescreen#itemAwaitingADecisionIsNotQueued@the clause that leaves an item awaiting a decision to its owner@s|^  if \[ "$verdict" = "$queued_verdict" \] && \[ "$awaiting_decision" -eq 1 \]; then$|  if false; then|'
  '17.2@-@tools/loop/run.sh@run#awaitingDecisionIsNotEscalatedAgain@the run not re-escalating an item that already carries the escalation label@s|^    \| select(.*alreadyEscalated.*$|    \| select(true)|'
  '18.1@-@tools/loop/worktree.sh@worktree#refusesABranchWhoseReviewFailed@adoption deciding on the verdict the reviewer left on the branch@s|^  case "\$review_state" in$|  case "" in|'
  '18.2@-@tools/loop/run.sh@run#recordsAFailedReviewOnTheBranch@the run committing the reviewer verdict onto the item branch@s|^        loop_worktree record-review-failure .*$|        : # the verdict is recorded nowhere but this run|'
  # 18.3/18.4 — a round whose reviewer never answered must not read like a pass (issue #262): the run announces
  # the round on the branch before the reviewer starts, and adoption refuses an announcement that holds no
  # answer. The two halves are separate invariants: without 18.4 nothing is announced at all, and the branch
  # carries neither a request nor an answer of the round that is running.
  '18.3@-@tools/loop/worktree.sh@worktree#refusesABranchWhoseReviewRoundNeverAnswered@adoption refusing a round that was announced and never answered@s|review-unanswered|adoptable|'
  '18.4@-@tools/loop/run.sh@run#announcesAndRecordsTheReviewRound@the run announcing the review round on the item branch before its reviewer starts@s|^        loop_worktree record-review-round .*requested .*$|        : # the round is announced nowhere but this run|'
  '25.1@-@tools/loop/lib.sh@worktree#keepsSourcesNotBuildOutput@the symlink refusal that keeps the cleanup inside a kept worktree@s|^  if \[ -L "$target" \]; then$|  if false; then|'
  '25.2@-@tools/loop/loop-clean.sh@clean#reportsWithoutApplyAndRemovesWithIt@the age gate that keeps a scratch tree a live suite may be writing into@s|^  if \[ -z "$(find "$dir" -maxdepth 0 -mmin +"$stale_minutes" 2>/dev/null)" \]; then$|  if false; then|'
  '19.1@-@tools/loop/run.sh@run#reviewBudgetIsARecordedValue@the round budget coming from the recorded value instead of a literal@s|^    round_cap="$max_review_rounds"$|    round_cap=2|'
  '19.2@-@tools/loop/review-arm.sh@run#aCorrectiveRefusalEarnsOneMoreRound@the extra round a corrective refusal earns@s|^    if \[ "$corrective_round_used" -eq 0 \] && \[ "$corrections_only" = "yes" \]; then$|    if false; then|'
  '19.3@-@tools/loop/run.sh@run#escalationCarriesTheDecision@the escalation carrying the reviewer decision@s|^      if \[ -n "$decision_field" \]; then$|      if false; then|'
  # The round a corrective refusal buys is handed the corrections, not the change again (issue #245): the diff's
  # base is that round's own, and the refusing report travels in the prompt. One mutation per half — the case
  # asserts the narrowed range first and the quoted findings second.
  '40.1@-@tools/loop/run.sh@run#aCorrectiveRoundIsHandedTheCorrections@the base the extra round_diff is built from@s|^      write_review_diff "\$diff_base" "\$diff_file"$|      write_review_diff "\$base" "\$diff_file"|'
  '40.2@-@tools/loop/review-arm.sh@run#aCorrectiveRoundIsHandedTheCorrections@the refusing report the extra round reads@s|^      correction_scope=\$(review_correction_scope "\$diff_base" "\$reviewer_report")$|      correction_scope=""|'
  # The section names `{{DIFF_PATH}}`/`{{CHANGE_ROOT}}` itself, so the pair it is substituted from has to be the
  # *first* one: rendered last, the paths the section names survive as literal placeholders and the round that
  # exists to verify corrections points its reviewer at a file called `{{DIFF_PATH}}` (item #245's round-1 review).
  # Two expressions, because the defect is an order: the pair is deleted from the head and appended after the last.
  '40.3@-@tools/loop/child.sh@run#aCorrectiveRoundIsHandedTheCorrections@the correction section substituted before the paths it names@s|^    "CORRECTION_SCOPE=\${2:-}" "PRE_GATE=\${3:-}" \\$|    "LOOP_REORDERED=1" \\|;;s|^    "REVIEW_EXCLUDE=\${review_exclude_spec:-none}" "REVIEW_WALL_CLOCK=\$(child_cap "\$(child_role "\$1")")"$|& \\\n    "CORRECTION_SCOPE=${2:-}" "PRE_GATE=${3:-}"|'
  '20.1@-@tools/loop/prescreen.sh@prescreen#itemAwaitingADecisionIsNotQueued@`alreadyEscalated` following the label rather than the hold@s|^    if \[ "$awaiting_label" -eq 1 \]; then$|    if true; then|'
  '20.2@-@tools/loop/prescreen.sh@prescreen#escalatedItemKeepsItsBranchAsEvidence@the awaiting clause not overwriting the branch the adoption path reads@s|^  if \[ "$verdict" = "$queued_verdict" \] && \[ "$awaiting_decision" -eq 1 \]; then$|  if [ "$awaiting_decision" -eq 1 ]; then|'
  '21.1@-@tools/loop/prescreen.sh@prescreen#aHoldWithNoDecisionIsNotADecision@a hold with no recorded decision reported as a hold rather than as a decision@s|^      verdict="$held_verdict"$|      verdict="$decision_verdict"|'
  '21.2@-@tools/loop/labels.sh@labels#holdCarriesItsReason@the reason a hold writes travelling with the state as a comment@s|^    comment_only=1$|    comment_only=0|'
  '21.3@-@tools/loop/run.sh@run#staleSkipAsksItsQuestion@the escalation a stale skip owes instead of a bare hold nobody can answer@s|^        \|\| \[ "\$skip_verdict" = "falsified" \] \|\| \[ "\$skip_verdict" = "stale" \]; then$|        \|\| [ "$skip_verdict" = "falsified" ]; then|'
  '22.1@-@tools/loop/prescreen.sh@prescreen#harnessItemsLeadTheQueue@the category lead ranking a leading defect ahead of every other item@s#^    | ($lead + $tail);$#    | (($lead + $tail) | sort_by([class_rank($worked), .issue]));#'
  # The pin is the queue's one per-item override (capability `loop-queue-pin`): without the lift a pinned item keeps
  # the rank the class and category keys give it, so a pinned harness improvement sits at the tail the interval puts
  # it in and the case sees no rank 1. One expression, because the whole of the pin is that one select.
  '259.1@-@tools/loop/prescreen.sh@prescreen#aPinnedItemLeadsTheQueue@the pin lifting a pinned item ahead of the category lead@s#| map(select(.pinned)) |#| map(select(.pinned and false)) |#'
  # The rank is the order the run works (issue #824's first live run started #823, rank 29, while a next-up item stood
  # at rank 1): the records leave the pre-screen sorted by the rank the previous stage computed.
  '260.1@-@tools/loop/prescreen.sh@prescreen#theQueueIsWrittenInRankOrder@the sort that makes the rank the order the run works@s#^records=$(printf .%s. "$ranked" | jq -c .sort_by.*$#records="$ranked"#'
  # A live change directory holding only its `.openspec.yaml` has lost every artifact; the pre-screen arm must
  # name it `change-empty=<path>` and return LOOP_REFUSE before any item is worked (issue #1530).
  '1530.1@-@tools/loop/prescreen-arm.sh@run#aChangeEmptiedUnderTheRunIsNamed@the change-empty refusal flag (issue #1530)@s#^      if \[ -z "\$other" \]; then$#      if false; then#'
  '20.3@-@tools/loop/run.sh@run#stopReasonIsPrintedAndReported@the run recording the reason it stopped on every exit path@s|^  loop_state stop "$1" >/dev/null 2>&1 .. true$|  : # the reason is printed and not recorded|'
  '20.4@-@tools/loop/run.sh@run#aZeroRoundBudgetIsRefused@the refusal of a review budget that never runs@s|^case "$max_review_rounds" in .*$|: # the mutation accepts a budget that never runs|'
  '23.1@-@tools/loop/child.sh@run#childOutlastingTheWallClockIsCut@the wall-clock that ends a child instead of waiting for it for ever@s|^    if \[ \$(( now - started )) -ge "\$cap" \]; then$|    if false; then|'
  # 23.2 is issue #227's bound: the run's own deadline ends a child instead of the cap alone. The `stop_run` the
  # same arm writes has no record of its own: on the ordinary path `next` overwrites it with the deadline it names
  # anyway, so a mutation of that line goes unnoticed — its value is the run killed between the child and `next`,
  # which no case reaches deterministically.
  '23.2@-@tools/loop/child.sh@run#childIsEndedAtTheRunsDeadline@the deadline that ends a child outliving the run@s|^    if \[ "\$deadline_epoch" -gt 0 \] \&\& \[ "\$now" -ge "\$deadline_epoch" \]; then$|    if false; then|'
  '24.1@-@tools/loop/worktree-arm.sh@run#hostBelowTheFloorBlocksTheItemAndStops@the host read that records a starved item instead of starting it (issue #209)@s|^  if \[ -n "\$free_mib" \] && \[ "\$free_mib" -lt "\$min_free_mib" \]; then$|  if false; then|'
  # The adapter sits beside the engine (`tools/pi-child-events.sh`, named by `LOOP_AGENT_CMD`), so its record
  # reaches it through `../` and resolves against the engine directory like every other file here. One string
  # in place of two argv words is the whole defect (measured 2026-10-20): the agent rejects the option, the
  # child dies in seconds, and the run reads that as an item that blocked.
  '26.1@-@../pi-child-events.sh@adapter#modeFlagIsItsOwnArgument@the mode flag handed to the child as two argv words, not one (measured 2026-10-20)@s|^mode=(--mode json)$|mode="--mode json"|'
  # 26.2 reaches the guard through the engine directory it lives in. Removing it hands every child that runs
  # the loop's tooling in another tree the running run's state path again (issue #214).
  '26.2@-@tools/loop/lib.sh@state#inheritedStatePathOutsideTheTreeIsIgnored@the guard that ignores a run identity named from outside this tree (issue #214)@s|^  if loop_path_outside_tree "\$LOOP_STATE_FILE" "\$LOOP_ROOT"; then LOOP_STATE_FILE=""; fi$|  : # the mutation keeps the inherited path|'
  # The classification that tells a child which never started from one that worked the item and failed: without
  # it every unread item is an item fault again, and one environment fault costs the run a decision slot per item
  # and stops it on "two consecutive items ended blocked" (measured 2026-10-20, issue #212). Two shapes assert it,
  # because the status is not what the classification may read: an adapter that refused the child's argv leaves
  # exit 1 and a complaint (#212), a provider that refused every call leaves exit 0 and a 0-byte answer (#742).
  '27.1@-@tools/loop/run.sh@run#childThatNeverStartedIsTheRunsFault@the classification that keeps a child which never started off the item (issue #212)@s|^  if \[ -z "\$verdict_claim" \] && \[ -z "\$timeout_claim" \] && \[ -z "\$empty_tree_reading" \] && \[ "\$head_now" = "\$base" \]; then$|  if false; then|'
  '27.2@-@tools/loop/run.sh@run#aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault@the same classification read from the answer rather than the status (issue #742)@s|^  if \[ -z "\$verdict_claim" \] && \[ -z "\$timeout_claim" \] && \[ -z "\$empty_tree_reading" \] && \[ "\$head_now" = "\$base" \]; then$|  if false; then|'
  # 27.x — the process group a layer of the loop started, and the process the leftover report reads (issue #213).
  # The group kill is implemented once, in `lib.sh`, because the suite and the run must not drift on *how* they
  # end what they started (D16): 28.1 is that one implementation, 28.3 is the run's call site.
  '28.1@-@tools/loop/lib.sh@clean#interruptedSuiteEndsItsProcessGroup@the one implementation of ending a process group a layer of the loop started@s#^  kill -s TERM -- -"\$pgid" 2>/dev/null || return 0$#  return 0#'
  '28.2@-@tools/loop/loop-clean.sh@clean#reportsAndEndsAProcessLeftInAScratchTree@the report reading a process working directory inside a tree it removes@s|^  done <<< "\$(leftover_pids "\$dir")"$|  done <<< ""|'
  '28.3@-@tools/loop/run.sh@run#interruptedRunEndsTheChildItStarted@the run trap ending the child it started, not only the run@s|^  loop_end_group "\$active_child"$|  : # the mutation ends the run and leaves its child|'
  # 29.x — the decision queue holds only what a person can answer (issue #225): a block states its own question,
  # and a closure takes the label that asked for a decision off the item it ends.
  '29.1@-@tools/loop/run.sh@run#blockedItemAsksItsOwnQuestion@the question a block asks when the reviewer wrote none (issue #225)@s|^\*\*The decision:\*\* retry the item, or abandon it.*$|:|'
  '29.2@-@../issues/close.sh@labels#closeRemovesTheDecisionLabel@the closure taking the decision label off the item it ends (issue #225)@s|^    remove_args=(--remove-label "\$decision_label_closed")$|    remove_args=()|'
  '29.3@-@tools/loop/run.sh@run#aBlockedItemCarriesTheWorkersDecision@the worker decision read beside the reviewer one (issue #960)@s#^      \[ -n "$decision_field" \] || { decision_field=.*$#      :#'
  # 29.4–29.5 — a block whose class is a fault of the run's own child (issue #961): the arm that reads the class
  # before it escalates, and the refusal that keeps a cut carrying a finding about the item out of the record.
  '29.4@-@tools/loop/run.sh@run#aRunFaultBlockAsksNoQuestion@the block arm reading the class before it escalates (issue #961)@s#^  case "\$stop_reason" in child-failed|uncommitted|unverified) outcome="cut"#  case "\$stop_reason" in none) outcome="cut"#'
  '29.5@-@tools/loop/state-item.sh@state#aCutNamesTheRunFaultThatEndedIt@the refusal beside a cut (issue #961)@s#^    cut:\*) loop_die #    cut:*) : #'
  '29.6@-@tools/loop/run.sh@run#aReviewersDecisionOutranksTheWorkers@the reviewer decision kept ahead of the worker one (issue #960)@s#^      \[ -n "$decision_field" \] || { decision_field=.*$#      decision_field="$worker_decision"#'
  # 29.7–29.9 — a path no child of the run could have written is not a write (issues #958, #962): the filter is read
  # at the source of each reading, so removing it where the readings differ decides the phase on an editor's swap file.
  '29.7@-@tools/loop/child.sh@run#anEditorSwapFileIsNotAChildsWrite@the filter applied where the two project-tree readings differ (issue #958)@s#^  if project_state_differs "$before" "$after"; then$#  if [ "$before" != "$after" ]; then#'
  '29.8@-@tools/loop/worktree.sh@worktree#anIdeBuildDirectoryDoesNotBlockTheMerge@the landing reading the tree as the filter leaves it (issue #962)@s#^  dirty=$(gitr status --porcelain -uall | loop_drop_ignorable_writes untracked)$#  dirty=$(gitr status --porcelain -uall)#'
  # 29.9 — the run's own reading without `-uall`: an untracked directory collapses to `?? newmodule/`, no pattern
  # matches that name, and a language server's build output stops the item again (issue #958).
  '29.9@-@tools/loop/evidence.sh@run#anEditorSwapFileIsNotAChildsWrite@the run reading its own tree file by file, so a build directory an untracked parent hides is not a difference (issue #958)@s@^  git -C "\$LOOP_ROOT" status --porcelain -uall 2>/dev/null$@  git -C "\$LOOP_ROOT" status --porcelain 2>/dev/null@'
  # 29.10 — the landing dropping a *tracked* entry too: the filter becomes a licence to merge over a tracked edit whose
  # name it covers, which `worktree#aTrackedEditStillBlocksTheMerge` refuses (issue #962).
  '29.10@-@tools/loop/worktree.sh@worktree#aTrackedEditStillBlocksTheMerge@the landing dropping only untracked entries, so a modified tracked file the pattern covers still refuses (issue #962)@s#^  dirty=$(gitr status --porcelain -uall | loop_drop_ignorable_writes untracked)$#  dirty=$(gitr status --porcelain -uall | loop_drop_ignorable_writes)#'
  # 30.x — a falsified skip is a finding, not a question (openspec change `falsified-items-close-in-the-loop`):
  # without the verdict the item goes back to the escalation it used to take.
  '30.1@-@tools/loop/run.sh@run#falsifiedSkipClosesWithItsMeasurement@the verdict that tells a measured falsification from an ordinary skip@s|^    outcome="falsified"$|    outcome="skipped"|'
  # The claim is read again after the review (openspec task 1.4): without the re-read, a falsification whose
  # tree moved during a corrective round is still closed as mis-diagnosed.
  '30.2@-@tools/loop/run.sh@run#falsificationWithAChangedTreeIsBlocked@the second read of the tree after the review of a falsification@s|^    if \[ "\$head_now" != "\$base" \]; then$|    if false; then|'
  # Without the retry, an answer cut on its way to the file is read as a refusal again: the round buys a second
  # worker and the item is blocked and escalated although every scenario in the report passed (issue #224).
  '31.1@-@tools/loop/review-arm.sh@run#aCutReportIsRetriedInsteadOfRefused@the retry of a report that arrived cut on its way to the file (issue #224)@s|^ *if \[ -z "$reviewer_deadline" \] && \[ -z "$(report_field "$reviewer_report" LOOP-TIMEOUT)" \] &&$|      if false \&\&|'
  # 32.1 — a base that moved under the run stops it with a reason; the silent exit is what the case catches.
  '32.1@-@tools/loop/worktree-arm.sh@run#staleBaseStopsTheRunWithItsReason@the stop that records why a stale base ended the run@s|^      \*"base moved"\*) stop_run "|      *"base moved"*) : "|'
  # 33.x — a branch is decided by what it *carries* (issue #232). 33.1 is the credit: without it an archived
  # change another item's commit added is the branch's own, which is how #230's refusal came to name an
  # unrelated change. 33.2 is the verdict: a blocked attempt is work, not a question nobody asked.
  '33.1@-@tools/loop/worktree.sh@worktree#doesNotAdoptAChangeCreditedToAnotherIssue@the commit subject that credits an archived change to this branch and its issue (issue #232)@s|^  gitr log -1 --format=%s "\$added" 2>/dev/null \| grep -qF "(#\$issue)" \|\| return 0$|  : # the mutation credits the branch with any change it holds|'
  '33.2@-@tools/loop/prescreen.sh@prescreen#aBlockedAttemptBranchIsWork@the verdict that reads a blocked attempt as work instead of as a decision (issue #232)@s#^        unfinished\|rework-cut\|adoptable)$#        unfinished-set-aside)#'
  # 34.x — the four properties of issue #191's phase lines, one mutation each: the text is streamed while the
  # pre-screen runs, the same bytes are kept, a line has an elapsed field, and no line is ever read back into
  # the state file. Each is exercised by the case that owns its scenario, so a property that stops being true
  # turns exactly one case red.
  '34.1@-@tools/loop/run.sh@run#prescreenAnnouncesItselfBeforeItReturns@the stream that reaches the terminal while the pre-screen runs (issue #191)@s#\| tee "\$prescreen_log"#\| cat > "\$prescreen_log"#'
  '34.2@-@tools/loop/run.sh@run#prescreenAnnouncesItselfBeforeItReturns@the kept copy of the pre-screen text in the state directory (issue #191)@s#\| tee "\$prescreen_log"#\| tee /dev/null#'
  '34.3@-@tools/loop/lib.sh@run#everyPhaseBoundaryIsPrinted@the elapsed field of a phase line (issue #191)@s#"\$(fmt_elapsed \$(( \$(date +%s) - LOOP_PROGRESS_STARTED )))"#""#'
  '34.4@-@tools/loop/lib.sh@run#everyPhaseBoundaryIsPrinted@the rule that a phase line is terminal output and never a state field (issue #191)@s#^  local phase="\$1"; shift$#  local phase="\$1"; shift; jq --arg l "loop: \$phase" '"'"'.run.progressNote = \$l'"'"' "\$LOOP_STATE_FILE" > "\$LOOP_STATE_FILE.n" 2>/dev/null \&\& mv "\$LOOP_STATE_FILE.n" "\$LOOP_STATE_FILE"#'
  '34.5@-@tools/loop/run.sh@run#everyPhaseBoundaryIsPrinted@the report path on the item line, the view a person can read while the item is worked (issue #191)@s# — its report is written to \$item_dir/worker-report\.md##'
  # 35.1–35.3 — a branch is read by patch identity, not by ancestry (issue #228). 35.1 restores the ancestry
  # question in the one helper all three sites ask, which is the defect itself: a branch landed as a commit of
  # the loop's own becomes "1 commit the base does not have" again and the item is refused for ever.
  '35.1@-@tools/loop/lib.sh@worktree#reusesABranchWhoseWorkAlreadyLanded@the patch identity a branch is read by, instead of its commit objects@s|git -C "\$repo" cherry "\$base" "\$branch" 2>/dev/null|git -C "$repo" log --format="+ %h %s" "$base..$branch" 2>/dev/null|'
  # 35.2 — removed with #232's verdict split: the case it named (`prescreen#landedBranchIsNotADecision`) can
  # no longer notice it, because a branch that carries commits and no archived change of its own is *work* now,
  # whatever its patches say. Patch identity still has an owning case and mutation in `lib.sh` (35.1) and in the
  # report (35.3).
  '35.3@-@tools/loop/report.sh@report#landedBranchIsNoAction@the report counting what a branch carries by patch@s|loop_unlanded_commits "\$LOOP_ROOT" "\$base" "\$branch"|git -C "$LOOP_ROOT" log --format="+ %h %s" "$base..$branch" 2>/dev/null|'
  # 36.1 — the item's comments are asked for, so the recorded decision can reach the worker (issue #196). The
  # mutation asks for the six fields the runner asked for before, and the package then states `recorded: none`
  # for an item nobody left undecided. The fixture `gh` filters by `--json` exactly as the real CLI does, which is
  # what makes the omission observable at all.
  '36.1@-@tools/loop/worktree-arm.sh@run#workPackageCarriesTheRecordedDecision@the comments the run asks the tracker for, so the recorded decision reaches the package@s|loop_issue_json "\$issue" --comments|loop_issue_json "$issue"|'
  # 37.1 — the reviewer's task states what the round may run (issue #236): without the gate in the read-only
  # list, item 3 is answered by running the suite again, which is the 4 min 1 s the item measured.
  '37.1@-@tools/loop/prompts/reviewer.md@prompt#reviewerIsBoundedToReading@the gate named in the read-only list the reviewer is given (issue #236)@s|do not run the gate|do not run that|'
  # 37.2 — item 3 is the line that invited the suite run (issue #236): restored to "is the count a real
  # execution", the task leaves the runner as the way to answer it and the case must notice.
  '37.2@-@tools/loop/prompts/reviewer.md@prompt#reviewerIsBoundedToReading@item 3 asking for the tally the evidence carries instead of a second execution (issue #236)@s|Read the tally it carries; never reproduce it by running the gate\.|Is the count a real execution?|'
  # 38.1 — the worker names the change's surface before it fixes the plan (issue #238): without the step, the plan
  # is estimated against its first file, which is how a "two functions" plan landed as 292 lines over six.
  '38.1@-@tools/loop/prompts/worker.md@prompt#workerNamesTheChangeSurfaceBeforeThePlan@the surface pass that sets the plan estimate (issue #238)@s|Count the surface before the plan is fixed\.|Plan the change first.|'
  # 39.1 — the block names the checks the pathspec owes, read from `gate.sh --plan`, the one place that decides
  # them (issue #246). Without it the worker is back to walking the tree for each check it might owe.
  '39.1@-@tools/loop/measure.sh@measure#namesTheOwedChecksInOneBlock@the owed checks the block names (issue #246)@s|^  while IFS= read -r cmd; do$|  while false; do|'
  # 39.2 — two open changes are named as ambiguous instead of guessed between (issue #246, review round 1): the
  # count that makes them ambiguous is pinned to one, so the block is back to measuring whichever change sorts
  # last while the worker reads a stranger's scenario count.
  '39.2@-@tools/loop/measure.sh@measure#refusesToGuessWhichChangeItMeasures@the count that makes two open changes ambiguous (issue #246)@s|^  open_count=.*$|  open_count=1|'
  # 39.3 — a directory of more tallies than the block prints is not a directory of twenty (issue #246, review
  # round 1): without the line, the cap reads as the whole tree.
  '39.3@-@tools/loop/measure.sh@measure#saysHowManyTalliesItWithheld@the line that says how many tallies the cap withheld (issue #246)@s|^    item TALLY-MORE|    : # the mutation withholds the count|'
  # 54.x — the map covers every command the pipeline's check steps run (issue #242): without a pair, a landing that
  # breaks that step is green in the run and red in the pipeline, which is the shape that reddened `main` on
  # 2026-10-21. A profile whose map is one long quoted line can only be mutated in place, so the expressions delete
  # a pair from the copy the case reads. The labels are 54.x because 40.x is another change's (`run#aCorrectiveRoundIsHandedTheCorrections`).
  '54.1@-@tools/loop/loop.conf@gate#theMapCoversEveryPipelineStep@the pair that carries the build-inputs step in the map (issue #242; the second expression added 2026-11-05, issue #781, because the reader edge of #289 carries the same command)@s#tools/build-inputs\*|tools/tests/build-inputs-selftest.sh;##;;s#tools/sensors/sensors.json|tools/tests/build-inputs-selftest.sh;##'
  # 54.2 — the gate owes that step's check for a path the step reads (issue #242): without the pair the plan answers
  # `nothing owed` and exits 0 for a delta the pipeline refuses.
  '54.2@-@tools/loop/loop.conf@gate#aPipelineCheckIsOwedByItsPaths@the pair that owes the check over a path the step reads (issue #242)@s#tools/build-inputs\*|tools/build-inputs.sh --check;##'
  # 54.3 — the plan names every command the step runs (issue #242, review round 1): without the pair the case's two
  # older assertions still pass, and the mutation set the same step runs is owed by nobody.
  '54.3@-@tools/loop/loop.conf@gate#aPipelineCheckIsOwedByItsPaths@the pair that owes the build-inputs mutation list (issue #242)@s#tools/build-inputs\*|tools/tests/build-inputs-mutations.sh --list;##'
  # 54.4 — the plan names no command of another step (issue #242, review round 1): a pair that reaches the
  # portability check through the same glob makes the map claim the rejected option 2 while every positive
  # assertion still passes.
  '54.4@-@tools/loop/loop.conf@gate#aPipelineCheckIsOwedByItsPaths@a pair that reaches another step through a coarse glob (issue #242)@s#tools/build-inputs\*|tools/build-inputs.sh --check;#tools/build-inputs*|tools/build-inputs.sh --check;tools/build-inputs*|tools/check-portability.sh;#'
  # 54.5/54.6 — the map's path side is a hand-kept reader copy (issue #289): a path a check reads but that no
  # glob of that step names owes none of its commands, so a project value planted in the loop's configuration —
  # or in an engine `Check portability` scans — is green in the run while the step reddens.
  '54.5@-@tools/loop/loop.conf@gate#aPathACheckReadsOwesThatStepsCommandSet@the pair that owes the portability check for a path it reads, the loop configuration (issue #289)@s#tools/loop/\*|tools/check-portability.sh;##'
  '54.6@-@tools/loop/loop.conf@gate#aPathACheckReadsOwesThatStepsCommandSet@the pair that owes the portability check for an engine it scans (issue #289)@s#tools/issues/\*|tools/check-portability.sh;##'
  # 54.7-54.10 — the reader edges measured for the second step (issue #289's review, P1): `Check issue tooling`
  # greps `tools/loop/*.sh` and `tools/sensors/*.sh` and reads `tools/sensors/sensors.json`, and the configs
  # `tools/tooling.json` and `tools/sensors/sensors.json` are read by the steps above as well.
  '54.7@-@tools/loop/loop.conf@gate#aPathACheckReadsOwesThatStepsCommandSet@the pair that owes the issue tooling step for an engine its case greps (issue #289)@s#tools/loop/\*|tools/issues/tests/issue-tooling-selftest.sh;##'
  '54.8@-@tools/loop/loop.conf@gate#aPathACheckReadsOwesThatStepsCommandSet@the pair that owes one command of that step besides its self-test (issue #289)@s#tools/loop/\*|tools/mutate.sh --mutations tools/issues/tests/status-mutations.json --list;##'
  '54.9@-@tools/loop/loop.conf@gate#aPathACheckReadsOwesThatStepsCommandSet@the pair that owes the portability check for the profile it reads (issue #289)@s#tools/tooling.json|tools/check-portability.sh;##'
  '54.10@-@tools/loop/loop.conf@gate#aPathACheckReadsOwesThatStepsCommandSet@the pair that owes the build-inputs step for the registry it reads (issue #289)@s#tools/sensors/sensors.json|tools/build-inputs.sh --check;##'
  # 54.11 — a leg's group selection is the map's own driver entry with a narrowing appended (issue #781): without
  # the strip, the suite the pipeline runs as three legs names the driver as a command the map does not carry, so
  # the loop's suite is red for a landing the pipeline would accept.
  '54.11@-@tools/loop/tests/cases/gate.sh@gate#theMapCoversEveryPipelineStep@the strip that reads a leg'"'"'s group selection as the driver'"'"'s own entry (issue #781)@s|^  strip() .*$|  strip() { sed -e '"'"'s/ --from-git [^ ]*$//'"'"'; }|'
  '54.12@-@tools/loop/loop.conf@gate#aPathNoGlobNamesIsRedNotGreen@the pair that owes the census for every tracked path (issue #943)@s#;\*|bash tools/check-gate-coverage.sh##'
  # 41.x — the lock that keeps one run per repository, taken before the run writes anything (measured
  # 2026-10-22: the run that started at 19:34 replaced the state of the run that started at 18:46, merged
  # that run's unfinished item into main and closed it, and was refused at the lock two minutes into a
  # 240-minute budget). One mutation per invariant: the order, the liveness, the report's wording.
  '41.1@-@tools/loop/run.sh@state#aRefusedRunLeavesTheLiveStateAlone@the lock taken before the run writes anything@s|^loop_state lock --owner "\$\$" \|\| exit \$?$|: # the mutation takes no lock at all|'
  '41.2@-@tools/loop/state-run.sh@state#aDeadOwnersLockIsTakenOver@the liveness of the lock'"'"'s owner@s|^    if \[ -n "\$holder_pid" \] && kill -0 "\$holder_pid" 2>/dev/null; then$|    if true; then|'
  '41.3@-@tools/loop/report.sh@report#aKilledRunIsNotALiveRun@the report telling a run whose process is gone from one that is going@s|^if \[ "\$owner_pid" -gt 0 \] && \[ -z "\$stop_reason" \] && ! kill -0 "\$owner_pid" 2>/dev/null; then$|if false; then|'
  # 42.x — the branches the loop made (measured 2026-10-22: 43 of 53 local branches were already in the
  # base and nothing removed them). One mutation per invariant: the worktree's release, the deletion, the
  # sweep's own question, and the report's second line.
  '42.1@-@tools/loop/worktree.sh@run#aMergedBranchIsRemoved@the worktree released from the branch it holds@s|^    gitw switch --detach >&2 \|\| loop_die "release-branch: could not release the worktree from \$branch"$|    : # the mutation leaves the worktree on the branch|'
  '42.2@-@tools/loop/worktree.sh@run#aMergedBranchIsRemoved@the deletion of the merged branch, so a branch the forge landed is kept@s|^    gitr branch -D .*$|    :|'
  '42.3@-@tools/loop/loop-clean.sh@clean#sweepsOnlyWhatIsInTheBase@the sweep asking what a branch carries@s|^    if unlanded=\$(loop_unlanded_commits "\$LOOP_ROOT" "\$base_commit" "\$branch"); then$|    if true; then|'
  '42.4@-@tools/loop/report.sh@report#landedBranchesAreNamedAsRemovable@the report naming the branches that can be removed@s|^printf .landed, removable: %s\\n. |printf "nothing removable: %s\\n" |'
  # 43.x — the record check (issue #264): a record quotes one line of one engine file, and nothing compared the two
  # until the gate owed the comparison: #227 gave `run.sh`'s child-start line the child's own completion record,
  # and `9.9`/`12.2` quoted the whole line, so both reported `MUTATION-DID-NOT-APPLY` and the two invariants they
  # own were falsified by nothing. 43.1 is the check's own refusal — without it a stale record is printed and the
  # check exits 0; 43.2 is the profile pair that makes the gate owe it; 43.3 is the shape of the defect: an edit
  # to the engine line the records quote, leaving them pointed at a line that is no longer there.
  # The record names a file *beside* the engine (`tools/loop/tests/loop-mutations.sh`), the shape records 26.1 and 29.2 already
  # use for a file the engine's own directory does not hold: `tools/loop/tests/loop-mutations.sh` under the `tools/loop/`
  # prefix it is not a member of resolves to `$engine/-mutations.sh`. The labels are 43.x and not 41.x because the
  # lock change took 41.x first (`#265`), and a label names one invariant for good.
  '43.1@-@tools/loop/tests/loop-mutations.sh@mutation#aStaleRecordIsNamed@the exit that fails a set whose record no longer applies (issue #264)@s|^  if \[ "$stale" -ne 0 \]; then$|  if false; then|'
  '43.2@-@tools/loop/loop.conf@gate#anEnginePathOwesTheRecordCheck@the profile pair that owes the record check for a path under the engine (issue #264)@s#tools/loop/\*|bash tools/loop/tests/loop-mutations\.sh --check;##'
  '43.3@-@tools/loop/child.sh@mutation#everyDeclaredRecordApplies@the anchor two records keep on the child-start line (issue #264)@s|^  ( cd "$LOOP_ROOT" \&\& $child_cmd "$1"; printf|  ( cd "$LOOP_ROOT" \&\& $child_cmd "$1" \&\& printf|'
  # 44.1 is the cap reaching further than the child's process group. The group is what `set -m` gives the child,
  # and a descendant that called `setsid` is in no group the two signals name: measured 2026-10-22 (issue #272),
  # the mutation harness a child had started kept mutating and restoring the worktree until seven minutes after
  # the run had recorded the child as ended, its last restore leaving the tree dirty for the next run. The sweep
  # is the same `loop_pids_under` test the self-test's teardown and `loop-clean.sh` report with, run over the
  # tree the survivor still names as its working directory.
  '44.1@-@tools/loop/child.sh@run#detachedProcessInTheWorktreeIsEndedByTheCap@the cap ending the processes the child left working in the tree, and naming each one (issue #272)@s|^    sweep=\$(loop_end_pids_under "$LOOP_WORKTREE")$|    sweep=""|'
  # 45.1 — the commit that outlived the child it belongs to. Measured 2026-10-22 (issue #271): the worker of
  # #262 was ended by the cap at 23:48 with mutation 19.2 applied, `end-item` committed that tree 18 s later, and
  # the dead arm stayed on `origin/fix/issue-262-…` until a person amended it by hand at 05:05. The mutation
  # restores the unconditional commit, so the case reads a branch the run must have left at the base.
  '45.1@-@tools/loop/run.sh@run#treeOfAChildTheCapEndedIsCommitted@the guard that leaves the tree of a child the run ended uncommitted (issue #271)@s|^  if \[ "\$last_exit" -eq "\$LOOP_CHILD_TIMEOUT" \] \|\| \[ -n "\$timeout_claim" \]; then$|  if false; then|'
  # 45.2 is the same rule at the second commit site, and it is a separate record because it is a separate guard:
  # the first one leaving the item's own worker uncommitted says nothing about the worker a refusing review round
  # sends the change back with (issue #271, found by that change's round-1 review — the requirement was universal
  # and this call site was left as it stood). The mutation restores the unconditional `end-item` there, so the
  # rework worker's half-applied tree lands in a commit on top of the item's own fix.
  '45.2@-@tools/loop/run.sh@run#treeOfACapEndedReworkOfARefusingRoundIsNotCommitted@the guard that leaves the tree of a rework worker the cap ended uncommitted (issue #271)@s|^      if \[ "\$round2_exit" -eq "\$LOOP_CHILD_TIMEOUT" \] \|\| \[ -n "\$round2_timeout" \]; then$|      if false; then|'
  # 46.1 is the stream that carries a suite output to the console while the suite runs. Measured 2026-10-23
  # (issue #269): the gate held a suite's whole output in a variable, so a gate that ran for eleven minutes
  # carried two lines and neither an operator nor a worker could tell a long suite from a stopped one. The
  # mutation ends the follower before it starts, so nothing is streamed and the console is silent until the step
  # ends — which is what the case that names it asserts. Since issue #315 the stream is a file the step's command
  # writes and the console follows; the follower is the whole of the streaming.
  '46.1@-@tools/loop/gate.sh@gate#theSuitesOutputReachesTheConsoleWhileItRuns@the stream that carries a suite output to the console while the suite runs (issue #269)@s|^    follow_stream "\$stream" "\$follow_stop" &$|    : # the mutation replays the output only when the step ends|'
  # 47.1 is the two fallbacks that turned a failed suite with no summary into one failing case (issue #268).
  # Measured 2026-10-23: a compiled step that died at configuration (`BUILD FAILED in 21s`, no test task reached its
  # action) was tallied `tests="1" failures="1"`, and the tally the run's own check reads said a test exists where
  # none executed. The mutation puts the fabrication back beside the error count, so the case that names it sees the
  # phantom case and the phantom failure both.
  '47.1@-@tools/loop/gate.sh@gate#aFailingSuiteWithNoSummaryInventsNoTest@the error count that keeps a suite which reported no summary from being tallied as one failing test (issue #268)@s|^  err=0$|  err=0; [ "$rc" -eq 0 ] \|\| { n=1; f=1; }|'
  # 48.x — the driver's compile, on the selection that needs it (issue #261). The labels are 48.x because
  # #273's merge took 49.x and 50.x while this change waited on a decision, and a label names one invariant for
  # good: the change's own dated evidence still prints `RED 49.1` from the run it measured before that merge.
  # 48.1 puts the compile back above the case list, which is where it was before a `--case` run of a shell-only case
  # paid for it (issue #261). It is the one call site a selection cannot skip: the driver reaches it before it knows
  # which cases it runs, so the poisoned `javac` the case installs is invoked whatever the selection is.
  '48.1@-@tools/loop/tests/loop-selftest.sh@driver#aCaseThatAsksForNoCoreCompilesNothing@the compile at the first case that asks for it, not above the case list (issue #261)@s|^  source "$root/$case_rel"$|core_ensure\n  source "$root/$case_rel"|'
  # 48.2 is the other half of 48.1: the marker is what makes the compile *once per suite* rather than once per
  # asking case. Without it a suite of two asking cases is still green — each case compiles again and is handed a
  # class path — so the invariant is invisible to an assertion and only a count catches it: the case installs a
  # `javac` that records every invocation, and the mutation makes it record two. The marker is read in one place only
  # — the claim block, not a fast path above it too — because a second read left this record mutating a line no
  # asking case reached: it reported `the case did not notice the mutation` while `--check` said it applied (issue
  # #1047).
  '48.2@-@tools/loop/tests/loop-selftest.sh@driver#theCoreIsCompiledOncePerSuite@the marker that keeps the compile to one per suite, not one per asking case (issue #261)@s|^  if \[ ! -f "$selftest_core_marker" \]; then$|  if true; then|'
  # 49.x — the suite's own selection and its record of what it cost. Measured 2026-10-23: one case under
  # `tools/loop/**` owes the whole self-test (723 s for 163 cases, serial) and the gate said nothing about it, so an
  # item that touched two files paid 723 s on every iteration (#261 paid eight) and the twelve minutes could only
  # be established with a stopwatch and a `ps`. One mutation per invariant: the group filter, the refusal of a
  # filter that names nothing, the duration in the gate's record.
  '49.1@-@tools/loop/tests/loop-selftest.sh@driver#aGroupFilterRunsOnlyItsOwnCases@the group filter that keeps a suite from running the cases of another group (2026-10-23)@s|^  if \[ -n "\$only_group" \] && ! matches "\$case_name" "\$only_group#\*"; then continue; fi$|  : # the mutation runs every case the suite declares|'
  '49.2@-@tools/loop/tests/loop-selftest.sh@driver#aFilterThatNamesNoCaseRefuses@the count the refusal of a filter that names no case depends on (2026-10-23; anchored 2026-11-05, issue #781: an unanchored expression took the nproc fallback instead of the counter)@/^count_matching() {/,/^}/s|^  printf .%s. "\$n"$|  printf .%s. 1|'
  '49.3@-@tools/loop/gate.sh@gate#theSummaryNamesWhatEachSuiteCost@the wall clock the gate records beside the suite that spent it (2026-10-23)@s|^  took=\$((st_ended\[slot\] - t0))$|  took=0|'
  '49.4@-@tools/loop/tests/loop-selftest.sh@driver#aGroupFilterRunsOnlyItsOwnCases@the summary that names the selection a filtered run made (2026-10-23, review round 1 P1)@s|^\[ -n "\$only_group" \] && selection=" --group \$only_group"$|: # the mutation names no selection|'
  # 50.x — a compiled path is read by the tree it sits in, and not by what its name ends in (issue #273). The rule
  # has two halves and either alone leaves the case it names green: 50.1 puts the basename pattern back, which makes
  # an archived evidence tally a compiled file again, and 50.2 removes the matcher's `set -f`, so the pattern
  # anchored to a module's tree is replaced by the names it matched in the working directory and the module's own
  # resource stops owing the build. The labels are 50.x and not 44.x because #272's sweep landed first with 44.1,
  # and a label names one invariant for good; the change's own archived evidence still prints `RED 44.1`/`RED 44.2`
  # from the runs it measured before this merge, which is what a dated log is.
  '50.1@-@tools/loop/loop.conf@gate#anArchivedArtefactOwesNoBuild@the profile reading a compiled path by its tree rather than by its name@s|^LOOP_GATE_COMPILED_PATTERNS="\*/src/\*|LOOP_GATE_COMPILED_PATTERNS="*.xml */src/*|'
  '50.2@-@tools/loop/gate.sh@gate#aModuleResourceOwesTheBuild@the matcher reading an anchored pattern as a pattern@s|\*) set -f|\*) true|'
  '945.1@-@tools/loop/gate.sh@gate#aCompiledPathAsksTheCommandItsTreeOwns@the pair matcher letting the first pair claim every path instead of the pair whose glob matches, so a delta in the shared tree asks the flavour task and never the whole-repository command (issue #945)@s|case "\$p" in \$glob) printf|case "$p" in *) printf|'
  '945.2@-@tools/loop/gate.sh@gate#theBaseRedOwesEveryCompiledCommand@the pre-flight consulting the delta paths instead of the pairs the profile names, so a compiled command no delta of this tree touches is owed by nothing (issue #945)@s|^    if \[ -n "\$every" \]; then$|    if [ -z "$every" ]; then|'
  # 51.1 — a tally's name is never a dotfile (issue #278). The profile's own command starts `./`, and a name taken
  # straight from the command keeps that leading `.`, so the one tally that records the build is hidden from a plain
  # `ls` and from a `*.xml` glob — the round-3 reviewer of #273 counted five files where the directory held six.
  '51.1@-@tools/loop/gate.sh@gate#aCompiledStepsTallyIsNotHidden@the ./ prefix stripped before the tally is named (issue #278)@s|\${cmd#\./}|\$cmd|'
  # 52.x — the gate reads the profile beside its own engine, and says which profile that was (issue #277). Measured
  # 2026-10-23 finishing #273: the run exported the profile of the project it was started in to every child, so a
  # change whose delta rewrote `LOOP_GATE_COMPILED_PATTERNS` was gated by the rule it was replacing, and the log named
  # no profile at all — the round-3 reviewer refused it, and the repair was a hand-pinned re-run. One mutation per
  # half: 52.1 hands the run's own profile to the child again, 52.2 takes the pin out of the log, and 52.3 makes a
  # pinned profile claim to be the one the engine ships.
  '52.1@-@tools/loop/run.sh@gate#theChildReadsTheProfileOfTheTreeItWorksIn@the run keeping its own profile out of a child that works in another tree (issue #277)@s|^export -n LOOP_CONF$|export LOOP_CONF="${LOOP_CONF:-$LOOP_DIR/loop.conf}"|'
  '52.2@-@tools/loop/gate.sh@gate#theGateNamesTheProfileItRead@the profile the gate read, named in the log it wrote (issue #277)@s|^    say "LOOP-GATE-PROFILE: \$LOOP_CONF_PATH"$|    : # the mutation names no profile|'
  '52.3@-@tools/loop/gate.sh@gate#theGateNamesTheProfileItRead@a pinned profile named as pinned, beside the one the engine ships (issue #277)@s|^  \[ "\$resolved/\$(basename "\$LOOP_CONF_PATH")" = "\$engine/loop.conf" \]$|  true|'
  # 53.x — a start the worktree refuses mid-run, and the three things the run owes when it ends on one (issue #284).
  # Measured 2026-10-23: the run stopped 166 minutes into an 8 h budget with `the item could not be started: loop:
  # 53.x — the mid-run attribution the refusal carried (issue #284) moved when an item's own recorded work became
  # discardable (2026-11-10, `run#aRecordedItemsLeftoversAreKeptAndTheStartGoesOn`): `53.1` (escalate the item the tree's
  # marker names), `53.2` (one record per item, a second account joining the note) and `53.3` (the stop reason naming the
  # item and its files) each pinned a line only the refusal's failure path now reaches — a tree whose owner this run
  # recorded but whose work cannot be written to a patch. No case reaches that path, so those records would report
  # `not noticed` rather than a proven invariant. What replaced them is 271.1 and 271.2: the same repair, read in the
  # direction the run now takes.
  # 53.1 — the report scans the kept worktree's own scratch root beside its own (issue #274). Measured 2026-10-23:
  # four `loop-selftest.*` trees and four poll loops under `.pi/worktrees/loop/.pi/tmp`, three of the trees past the
  # 120-minute threshold, and `loop-clean` printed its heading with no entry — the root a suite writes into is the
  # root of the tree it runs in, and the gate runs the suite inside the worktree.
  '53.4@-@tools/loop/loop-clean.sh@clean#reportsTheWorktreesScratchTreesToo@the report resolving the kept worktree own scratch root (issue #274)@s|^  worktree_tmp=\$(loop_tmp_dir_for "\$tree")$|  worktree_tmp=""|'
  # 53.2 — the two roots are compared as directories, so `--worktree .` (the same root written `$LOOP_ROOT/.`) is scanned
  # once instead of twice. Measured 2026-10-23 (issue #274's round-1 review): the strings never matched, so that
  # spelling printed two headings for one root and counted one tree's bytes twice.
  '53.5@-@tools/loop/loop-clean.sh@clean#worktreeDotSweepsTheOneRootOnce@the two roots compared as directories rather than as written (issue #274 review)@s|^  loop_same_dir "\$worktree_tmp" "\$LOOP_TMP_DIR" && worktree_tmp=""$|  : # the dedup removed|'
  # 53.x — the case set is selected by the files a delta touches (issue #276). 190 cases and 723 s of self-test were
  # owed for every `tools/loop/**` gate run because a case had no record of which file it exercises, while the
  # mutation harness had carried exactly that field since #235. One mutation per half: 53.6 leaves the profile's
  # `{base}` token unsubstituted, 53.7 makes the file set select every case, 53.8 removes the refusal a file set that
  # names nothing gets, 53.9 drops the rule that a core file owes the whole set, and 53.10 removes one token from a
  # case's declaration so the declaration is narrower than the case that carries it.
  '53.6@-@tools/loop/gate.sh@gate#theDeltaHandsASuiteTheBaseItMeasured@the base substituted into the suite the delta owes (issue #276)@s|^    cmd=\${cmd//\\{base\\}/\$base}$|    : # the mutation substitutes no base|'
  '53.7@-@tools/loop/tests/loop-selftest.sh@driver#aFileFilterRunsOnlyTheCasesTheDeltaOwns@the file set narrowing the selection instead of selecting everything (issue #276)@s|^  if ! delta_select "\$case_name"; then continue; fi$|  : # the mutation selects every case|'
  '53.8@-@tools/loop/tests/loop-selftest.sh@driver#aFileSetThatNamesNoCaseIsRefused@a file set that names no case refused rather than read as an empty suite (issue #276)@s|^if \[ "\$only_files" != " " \] && \[ "\$(count_files_matching)" -eq 0 \]; then$|if false; then|'
  '53.9@-@tools/loop/tests/loop-selftest.sh@driver#aCoreFileOwesEveryCase@a core file owing the whole set whatever the cases declare (issue #276)@s|^  core_files=\$(loop_case_core_files)$|  core_files=""|'
  '53.10@-@tools/loop/tests/cases/gate.sh@driver#everyCaseDeclaresTheFilesItCanReach@a declaration narrower than the case that carries it (issue #276)@s|^  # files: tools/loop/gate.sh tools/pi-child-events.sh tools/tooling.json$|  # files: tools/pi-child-events.sh tools/tooling.json|'
  '1122.1@-@tools/loop/tests/loop-selftest.sh@driver#aSecondCasesFileIsVisibleToBothStartUpReaders@the comparison handed the whole set the profile names rather than the one path it hard-coded (issue #1122)@s|^case_scan_files=("${case_paths\[@\]}")$|case_scan_files=("$root/tools/loop/tests/loop-cases.sh")|'
  '1123.1@-@tools/loop/tests/loop-selftest.sh@driver#aHunkInEachOfTwoCasesFilesSelectsBothCases@the hunk→case map reading every cases file the delta names rather than pinning the set to the one file (issue #1123)@s|^  case_rels+=(\"\$case_rel\")$|  case_rels=(\"tools/loop/tests/loop-cases.sh\")|'
  '53.11@-@tools/loop/tests/loop-selftest.sh@clean#suiteThatEndsNormallyEndsTheProcessItsCaseLeft@the sweep of the suite own scratch root on the way out, so a process a case left behind does not outlive it (issue #233)@s|^  loop_end_pids_under "\$tmp"$|  : # the mutation leaves the process behind|'
  # A delta no case declares (issue #779). The driver answered that file set with one outcome only — the refusal — and a
  # CI step handed a real delta needs the second: with `--allow-empty` the empty intersection is a statement naming the
  # delta, and without the flag the refusal stands byte for byte. One mutation, the flag's branch removed, so the
  # statement goes back to being a refusal; the case that reads the pair is the one named here.
  '80.1@-@tools/loop/tests/loop-selftest.sh@driver#anEmptyDeltaIsStatedWhenTheCallerAllowsIt@the empty intersection stated rather than refused when the caller has declared it expects one (issue #779)@s|^  if \[ "\$allow_empty" -eq 1 \]; then$|  if false; then|'
  # The pin compares the pipeline's command against the map's, and the delta the step is now handed is written as a
  # run-time substitution (`${{ steps.delta.outputs.args }}`). Narrowing the strip to the whitespace normalisation puts
  # that expression — and the `--group`/`--shard` selection beside it — back into the comparison, so the pin reports the
  # step as missing from the map, which is the state this tree was in from the leg split, before the normalisation
  # existed (issue #779).
  '80.2@-@tools/loop/tests/cases/gate.sh@gate#theMapCoversEveryPipelineStep@the run-time substitution the pipeline makes stripped before the map is compared (issue #779)@s|^  strip() { sed -e .*|  strip() { sed -e '\''s/  */ /g'\''; }|'
  # One suite per repository (issue #295): the lock is taken at all, the pattern that is a suite is told from the one
  # named case that is not, the lease lets a suite whose owner is gone take it over, and the release leaves the
  # repository free for the suite after it.
  '55.1@-@tools/loop/tests/loop-selftest.sh@driver#aSecondSuiteInOneRepositoryIsRefused@the lock that refuses a second suite in one repository (issue #295)@s|^  if ! mkdir "\$lock" 2>/dev/null; then$|  if false; then|'
  '55.2@-@tools/loop/tests/loop-selftest.sh@driver#aSecondSuiteInOneRepositoryIsRefused@the pattern a suite is, told from the one named case that is not (issue #295)@s|^  \[ -n "\$only_case" \] && ! is_glob "\$only_case" \|\| return 1$|  [ -n "$only_case" ] \|\| return 1|'
  '55.3@-@tools/loop/tests/loop-selftest.sh@driver#aSecondSuiteInOneRepositoryIsRefused@the release that leaves the repository free for the suite after it (issue #295)@s|^  \[ -z "\$selftest_lock" \] \|\| rm -rf "\$selftest_lock"$|  : # the mutation never releases the lock|'
  '55.4@-@tools/loop/tests/loop-selftest.sh@driver#aSecondSuiteInOneRepositoryIsRefused@the lease that lets a suite whose owner is gone take the lock over (issue #295)@s|^    if \[ "\$holder_pid" -gt 0 \] && kill -0 "\$holder_pid" 2>/dev/null; then$|    if true; then|'
  # 56.1 — the base a run records is the base *branch*'s commit, never the commit the project tree happens to have
  # checked out (issue #301). Measured 2026-10-24: the run was opened on `fix/issue-44-phone-diagnostic-locale`, so
  # `init` recorded that branch's `a0ca0f35` while `main` was `a0a15fe0`, 12 commits ahead since before the run
  # opened; the first `start-item` refused it as a stale base and the run ended with 0 items and 0 steps, the whole
  # pre-screen (3 min) being its only work. The mutation puts the `HEAD` read back in the place of the base branch.
  '56.1@-@tools/loop/state-run.sh@state#recordsTheBaseBranchNotTheCheckout@the base recorded from the base branch instead of the commit the checkout has@s|--verify --quiet "\$(loop_base_ref)"|HEAD|'
  # 56.2 — the run refuses a project tree that is not checked out on the base branch, because the landing step
  # merges into that tree (issue #301's review). Without the guard the measured state reaches the merge: the item
  # is blocked after its budget, or — on a fast-forwardable checkout — closed with its work never on the base.
  '56.2@-@tools/loop/run.sh@run#aCheckoutOffTheBaseBranchIsRefusedBeforeThePreScreen@the refusal of a run whose project tree is not on the base branch@s|^if \[ "\$checkout_ref" != "\$(loop_base_ref)" \]; then$|if false; then|'
  # 1815.1 — the run refuses a project tree whose index disagrees with HEAD before the pre-screen (issue #1815).
  '1815.1@-@tools/loop/run.sh@run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart@the refusal of a run whose project tree index disagrees with HEAD@s|^if \[ "\$staged_count" -gt 0 \]; then$|if false; then|'
  # 56.3 — the base branch is a key of the project's own configuration, and the environment may override it (issue
  # #303: the branch was reachable through the environment alone, so a ported project could name it nowhere it
  # commits). The mutation records the branch with an outright assignment, which the sourced configuration applies
  # *after* the environment — so the caller's `LOOP_BASE_REF` silently loses and every later reader descends from
  # the recorded branch instead.
  '56.3@-@tools/loop/loop.conf@state#baseBranchIsAConfigurationKey@the base branch recorded as a value an inherited environment may override (issue #303)@s|^LOOP_BASE_REF=.*$|LOOP_BASE_REF="main"|'
  # 57.1 — the landing step verifies that the project's own tree has the base branch checked out before it merges
  # into it (issue #308). Without the guard the merge acts on whatever branch that tree holds: a checkout that
  # merely fast-forwards absorbs the item's commits, the base stays where it was, and the item closes with its fix
  # on neither — the mechanism measured 2026-10-24 in `worktree#refusesToMergeIntoATreeOffTheBaseBranch`, where
  # HEAD answered 0 where 5 is owed.
  '57.1@-@tools/loop/worktree.sh@worktree#refusesToMergeIntoATreeOffTheBaseBranch@the checkout the landing step merges into being the base branch@s|^  if \[ "\$branch" != "\$(base_ref)" \]; then$|  if false; then|'
  # 57.2 — the base a run records is a commit the base *branch* carries, never just a commit `rev-parse` resolves
  # (issue #308). Without the ancestry test the record takes whatever the run computed, which is how an absorbed
  # merge read as an advance and the closure named a base that never carried the fix.
  '57.2@-@tools/loop/state-run.sh@state#setBaseRefusesACommitTheBaseBranchDoesNotCarry@the ancestry of a recorded base against the base branch@s|^  git -C "\$LOOP_ROOT" merge-base --is-ancestor "\$sha" "\$branch" 2>/dev/null \|\|$|  true \|\||'
  # 58.1–58.5 — an item blocked by a mechanism records which one stopped it (issue #280, the decision recorded on
  # it: keep both stop rules and make their spend attributable). Measured 2026-10-23 over the archive: 10 refusing
  # rounds cost 198.8 M tokens and 1 unmergeable attempt 22.9 M, both recorded as the one word `blocked`, so the
  # two could be told apart only by reading the note's prose. The five clauses are the two engine sites, the state
  # write, the mechanism printed in the report's own column, and the `-` that column prints for a row no mechanism
  # stopped; each is noticed by the case that names its mechanism. The last two were rewritten in review round 1:
  # `58.4` mutated the whole interpolation, which produced an invalid jq escape so the report died instead of the
  # column going missing, and nothing mutated the `-` a row with no mechanism prints (issue #280, round 1).
  '58.1@-@tools/loop/run.sh@run#reviewRoundsCapAtTwo@the class the refusing last round names, so the mechanism that stopped the item is written by nothing (issue #280)@s|^      step_classify refused last-round|      step_classify "" last-round|'
  # 862.1 — the landing is handed the reading the run already took (issue #862): `cmd_merge_item` re-judged the
  # project tree with a stricter rule than `outside_write_decides`, so a difference the run had placed in nothing
  # dropped a finished item. The record removes the reading, so the landing refuses a difference it cannot place
  # again — the arm that decides by what it was handed is the whole invariant.
  '862.1@-@tools/loop/worktree.sh@worktree#theLandingDecidesByTheReadingItIsHanded@the reading the landing is handed left out, so a difference the run placed in nothing refuses the merge again (issue #862)@s|^  if \[ "\$landing_decides" = "no" \]; then$|  if false; then|'
  '58.3@-@tools/loop/state-item.sh@state#aBlockedItemNamesTheMechanismThatStoppedIt@the mechanism written into the item record (issue #280)@s|^                  stopReason:(if \$sr == "" then null else \$sr end),$|                  stopReason:null,|'
  '58.4@-@tools/loop/state-readers.sh@report#wallTimeAndReasonInTheTable@the mechanism printed in a column of its own, beside the spend (issue #280)@s|if \$sc == "" then "-"|if true then "-"|'
  '58.5@-@tools/loop/state-readers.sh@report#wallTimeAndReasonInTheTable@`-` in the stop column of a row no mechanism stopped (issue #280)@s|if \$sc == "" then "-"|if false then "-"|'
  # 59.x — the self-test's cases run in a bounded pool, and what a case leaves behind ends with it (issue #260).
  # Measured 2026-10-22: 163 cases strictly one after another, 723 s, though every case already owned a throwaway
  # repository, a scratch tree and a process group of its own. One record per invariant: 59.1 bounds the pool to one
  # case at a time — the shape the suite had before the pool, with every case still green — and 59.2 leaves the sweep
  # over a case's own scratch root out, so what the case left behind is still standing when its slot is handed on.
  '59.1@-@tools/loop/tests/loop-selftest.sh@driver#theSuiteRunsItsCasesInAPool@the pool that starts the next case as one finishes, rather than one case at a time (issue #260)@s|^  while \[ "$running" -lt "$workers" \] && \[ "$started" -lt "$queued" \]; do$|  while [ "$running" -lt 1 ] \&\& [ "$started" -lt "$queued" ]; do|'
  '59.2@-@tools/loop/tests/loop-selftest.sh@driver#aCaseThatLeavesAProcessBehindIsSweptWithIt@the sweep of a case own scratch root before its slot is handed on (issue #260)@s|^  loop_end_pids_under "$dir/tree" --quiet$|  : # the mutation leaves the process behind|'
  # 60.x — the wait for a child looks at a fraction of a second, and the heartbeat reports elapsed seconds (issue
  # #259). Measured 2026-10-22: the poll and the join of the heartbeat beside it charged a child that answered at
  # once 1–2 s of pure sleep, and 40 % of `run#recordsAFailedReviewOnTheBranch` was sleep. One record per invariant:
  # 60.1 puts the whole second back in the poll — the run's wait outlasts a child that has already answered — and
  # 60.2 drops the elapsed-second test, so the heartbeat reports on every look and the configured interval stops
  # meaning seconds.
  '60.1@-@tools/loop/child.sh@run#theWaitEndsWhenTheChildDoes@the wait looking for the completion record below a whole second (issue #259)@s|^    sleep "\$poll"$|    sleep 1|'
  '60.2@-@tools/loop/child.sh@run#theProgressLineKeepsItsInterval@the heartbeat'"'"'s test on elapsed seconds rather than on the look it was woken by (issue #259)@s|^      \[ "\$elapsed" -ge "\$next" \] \|\| continue$|      : # the mutation reports on every look|'
  # 61.x — the measuring block carries the suite's declared case count and the gate's own timing, and both tasks
  # state the rule a quoted number follows (issue #244). Measured 2026-10-21 over `.pi/issue-loop/items/*/
  # reviewer-report-1.md`: 11 PASS against 29 FAIL, 147 `UNPROVEN` claims in the round-1 reports, most of them
  # numbers the change asserted and nobody measured. One record per invariant: 61.1 drops the declared count, 61.2
  # drops the gate's timing, and 61.3/61.4 remove the rule each task states — the worker's that a number is a
  # command's output, the reviewer's that a number with no such command is a correction rather than a refusal.
  '61.1@-@tools/loop/measure.sh@measure#printsTheSuiteCountAndTheGateTiming@the declared case count the block carries, so a suite count is a command rather than a tally by hand (issue #244)@s|^if \[ -n "\$suite_cmd" \]; then$|if false; then|'
  '61.2@-@tools/loop/measure.sh@measure#printsTheSuiteCountAndTheGateTiming@the gate timing summed from the tallies it wrote (issue #244)@s|^if \[ "\$gate_suites" -gt 0 \]; then$|if false; then|'
  '61.3@-@tools/loop/prompts/worker-reference.md@prompt#workerIsHandedTheMeasureBlock@the worker told that a quoted number is a command'"'"'s output in its record (issue #244; the paragraph is the reference file the prompt names since #1082)@s|^\*\*A number the change quotes is the output of a command in its record\.\*\*|A number is a guess.|'
  '61.4@-@tools/loop/prompts/reviewer.md@prompt#reviewerIsBoundedToReading@the reviewer told that a number no command produced is a correction, not a refusal (issue #244)@s|A number no command in the record produced is not a claim|A number may be taken on trust|'

  # 62.x — the loop's own bounds and its record of what a stopped run found (issue #308). Six invariants, six
  # records: the case bound itself, the guard that a bound answers only a case that outran it, the relay that carries
  # a running case's line into the suite's log, the call that ends the heartbeat with a signalled run, and the two
  # dirty-tree paths that keep the work they found. Measured before the change: 56 minutes of a 480-minute budget on
  # one case that nothing could end, and a killed worker's work reconstructed by hand. The ids were `61.1`–`61.6`
  # until this change met the branch where 61.x already belonged to another change (#244): a record's id is not
  # owned, so the second one to land takes the next free block.
  '62.1@-@tools/loop/tests/loop-selftest.sh@driver#aCaseThatBlocksIsEndedByItsOwnBound@the case bound the suite ends a case with (issue #308)@s|^  ( sleep "\$case_max"$|  ( sleep 99999|'
  '62.2@-@tools/loop/tests/loop-selftest.sh@driver#aCaseInsideItsBoundKeepsItsOwnVerdict@the pool reading a case'"'"'s own verdict instead of answering every case with the bound (issue #308)@s|^    if finish_case "\$slot"; then$|    if false; then|'
  '62.3@-@tools/loop/tests/loop-selftest.sh@driver#aRunningCasePrintsItsOwnLines@the relay that carries a running case'"'"'s own line to the suite (issue #308)@s#^    ( while IFS= read -r line; do$#    ( while false; do#'
  '62.4@-@tools/loop/run.sh@run#noProcessOfASignalledRunOutlivesIt@the call that ends the heartbeat with a signalled run (issue #308)@s|^  loop_end_pid "\$active_hb"$|  : # the mutation leaves the heartbeat|'
  '62.5@-@tools/loop/child.sh@run#treeOfACapEndedChildIsKeptAsAPatch@the patch a cap-ended child'"'"'s tree is kept in (issue #308)@s|^    keep_leftovers "\$issue"$|    : # the mutation keeps no patch|'
  # 62.6 pinned the patch a **refused** start kept (issue #308). That refusal no longer ends a run whose owner this run
  # recorded — its work is written to the patch and discarded, and `run#aRefusedStartKeepsTheLeftoversItFound` is gone with
  # the arm it described. What the record protected is 271.2, and 62.5 still pins the cap-ended child's patch.

  # 255.x — the evidence check reads the roots it scans from the project's configuration, and an engine may hold no
  # project path (issue #255). The check came out of the `fix-loop` skill, whose C4 looked for a leftover
  # `REVERT-CHECK MUTATION` marker under the literal `app/src` and so reported on this project's source from any
  # tree; it now reads `LOOP_EVIDENCE_SCAN_PATHS`/`LOOP_EVIDENCE_XML_DIR` from `tools/loop/loop.conf`. One record,
  # and the case it must be noticed by is `evidence#scansWhatTheProfileNames`: the mutation puts the retired
  # literal back where the configuration was read, so the marker the case plants under the root its own
  # configuration names is not reported — and a configuration that names no scan root is answered with a clean
  # report instead of the refusal the same case asserts.
  '255.1@-@tools/loop/evidence-check.sh@evidence#scansWhatTheProfileNames@the scan root read from the project configuration — the engine looks at a literal of its own instead (issue #255)@s#^    \[ -n "\$scan" \] || scan=\$(conf_value "\$conf_file" LOOP_EVIDENCE_SCAN_PATHS)$#    [ -n "$scan" ] || scan="app/src"#'

  # 63.1 — the step ends with the command it started, not with the pipe that command's output went into (issue
  # #315). Measured 2026-10-26: a `tools/loop/tests/loop-selftest.sh` step printed its verdict 565 s in and its own line read
  # `— 1237s`, because the pipeline stayed open while a writer the suite left behind held the write end — ~670 s of
  # gate after the verdict, on every run whose suite ended before its watchers expired. The mutation puts `tee` on
  # a pipe back in the command's place, so the step waits for the pipe's EOF again and the case that names it reads
  # a step that is still inside the gate long after its command exited.
  # Its three ampersands are escaped (`2>\&1`, the trailing `\&`): `sed`'s replacement expands an unescaped `&` to the
  # whole match, so the round-1 record rewrote the line into a corrupted one instead of restoring the pipeline, and
  # the case it reddened did so for a reason that was not the invariant's (issue #315, its round-1 review).
  # The pattern reads the step's two halves as `.*` (issue #311): the launch line now writes the step's completion
  # record beside the stream (`( $cmd; printf '%s\n' "$?" > "$status_file" ) >"$stream" 2>&1 < /dev/null &`), and a
  # record that quoted the `printf` would have to carry a `\n` through `sed`'s own escaping. What the mutation restores
  # is the shape, not the line.
  '63.1@-@tools/loop/gate.sh@gate#aStepEndsWithItsCommandNotWithItsWatchers@the step ending with the command it started, not with the pipe that command wrote into (issue #315)@s|^    \$cmd; printf .*$|    \$cmd 2>\&1 < /dev/null \| cat > "\$stream"; printf "%s\\n" "\$?" > "\$status_file" ) \&|'

  # 947.1 — the step's stdin is the empty device (issue #947). A step inherited the gate's stdin, which for a run
  # started from a shell is a terminal, and the group `set -m` gives the step is a *background* group there: measured
  # 2026-11-16, one child that read it was stopped by `SIGTTIN` and the whole pre-flight froze for its bound — 75
  # minutes of a 600-minute budget, and `kill -CONT` twice followed by `stty -tostop` left it in `do_signal_stop`
  # within two seconds. The mutation drops the redirect, so the step reads the caller's stdin again and
  # `gate#aStepCannotReadTheCallersStdin` reads a step that is still inside the gate at its bound.
  '947.1@-@tools/loop/gate.sh@gate#aStepCannotReadTheCallersStdin@the step started with an empty stdin of its own, so no child reads the caller'"'"'s and is stopped by SIGTTIN (issue #947)@s|2>&1 < /dev/null &$|2>\&1 \&|'

  # 63.2 — the step's own bound (issue #311). The gate bounded a child through the run's `LOOP_CHILD_MAX_SECONDS` and
  # a case through the suite's `LOOP_CASE_MAX_SECONDS`, and a step through nothing: measured 2026-10-25, one
  # `tools/loop/tests/loop-selftest.sh` step consumed a worker's whole wall-clock and the run ended that child with its gate
  # already green and its work uncommitted. The mutation makes the guard never fire, so the case that names the
  # bound reads a gate that is still inside a suite which never returns — the state the item was filed about.
  '63.2@-@tools/loop/gate.sh@gate#aStepIsBoundedAndTheOverrunNamesIt@the bound that answers a gate step which has not returned (issue #311)@s|^      if \[ .* -ge "\$step_max" \]; then$|      if false; then|'

  # 64.1 — the bound a phase is given, and the role's own key that may raise it (issue #1826). The item's gate used to
  # raise the ceiling of every child: with 2 700 s and 7 200 s recorded, every child ran 2 h 40 min, the 45-minute
  # bound never fired, and a worker that polled its own gate in ten-minute sleeps was cut at the item ceiling —
  # measured 2026-12-29 on #1790 (epic #1789), 438 cuts against 68 closures. The mutation drops the role's own key,
  # so the cap answers the floor for every role and the gate phase is given less than its own item's gate costs.
  '64.1@-@tools/loop/child.sh@child#TheItemGateDoesNotRaiseTheChildCap@the bound a phase is given and the key that raises it (issue #1826)@s|^    --prefix LOOP_CHILD_MAX_SECONDS --fallback "\$floor" --value)$|    --prefix LOOP_CHILD_MAX_SECONDS_NONE --fallback "\$floor" --value)|'
  # 64.2 — the other clock the run answers "may this item start?" with (issue #663). `next` refuses an item the
  # remaining budget cannot pay for, and the floor below what one item's gate owes lets an item start that pays for
  # its gate and loses the phases after a green round: the bound's own loss through the other door.
  '64.2@-@tools/loop/loop.conf@state#theItemFloorMaySitBelowWhatOneItemsGateOwes@the item floor never recorded below what one item'"'"'s gate owes (issue #663)@s|^LOOP_ITEM_FLOOR_MINUTES=.*$|LOOP_ITEM_FLOOR_MINUTES=45|'

  # 65.x — a run's report reads each item's spend against a recorded band (issue #662). Measured over the archive's
  # states: the per-item median rose from 9.51 M to 18.30 M tokens in three days and no report said a word, because
  # the tokens, the largest context and the run total were printed beside nothing. One record per site — the
  # run-level line and the table's column — and the case that names both is `report#anItemOverTheTokenBoundIsFlagged`.
  # A warning, never a stop: the mutation that matters is the one that makes the flag never fire, not one that
  # changes an outcome, because no outcome is derived from it.
  '65.1@-@tools/loop/report.sh@report#anItemOverTheTokenBoundIsFlagged@the run-level line that names the items above the recorded band (issue #662)@s|^if \[ "\$item_tokens_warn" -gt 0 \]; then$|if false; then|'
  '65.2@-@tools/loop/state-readers.sh@report#anItemOverTheTokenBoundIsFlagged@the table column that says how far above the band an item is (issue #662)@s|if \$over > 0 and \$tot != null and \$tot > \$over|if false|'

  # 66.x — the child is started without the project's context files, and its own phase prompt carries the routing
  # that was in them (issue #661). Measured over the archive (2026-10-27): the system prompt of every child opened
  # with a 25 624-character `project_context` section — 77 % of the 33 088-character system prompt — and that
  # section is charged on every turn, 9 151 of the 17 235 tokens a turn cost (`python3 tools/loop-spend.py`, probe
  # `evidence/sections-probe.py`). One record per invariant: 66.1 removes the context switch from the adapter, so
  # the child is handed the project's `AGENTS.md` again; 66.2 removes the section-list recipe from the worker's
  # route, so a child with no context files is sent to a guideline it cannot read by section.
  '66.1@-@../pi-child-events.sh@adapter#theChildIsStartedWithoutContextFiles@the context switch that keeps the project'"'"'s own context files out of a child'"'"'s prompt (issue #661)@s|^context=(--no-context-files)$|context=()|'
  '66.2@-@tools/loop/prompts/worker.md@prompt#thePhasePromptsCarryTheirOwnRoute@where the capabilities live, in the route a child with no context files is given (issue #661)@s|openspec/specs/|openspec/spec/|'

  # 67.x — a tool result over the recorded bound is cut and named, and the trim is recorded (issue #660). Measured
  # over the archive (2026-10-27): 59.2 M characters of tool output were injected once and 876.4 M tokens of it
  # re-read — 53 % of the 1.66 B the archive spent — while the median result is 825 characters and 9.0 % of the
  # 22 901 results are above the 8 000 the bound records (`python3 tools/loop-spend.py`, probe
  # `evidence/result-sizes.py`). One record per invariant: 67.1 stops the cut, 67.2 stops the line from naming the
  # size it cut, 67.3 stops the record, 67.4 stops the adapter from loading the rule with every child, 67.5 stops
  # the adapter from naming that record beside the child's event stream (the clause the spec names and round 1
  # left undefended), and 67.6 moves the pass-through's `at or under` boundary to `under`.
  '67.1@-@../pi-trim-result.mjs@trim#aResultAboveTheBoundIsTrimmedAndNamed@the cut itself, so an oversized result is handed over whole again (issue #660)@s|  return cut + trimNotice(tool, total, head, tail);|  return text;|'
  '67.2@-@../pi-trim-result.mjs@trim#aResultAboveTheBoundIsTrimmedAndNamed@the line that names the size the result had, so a cut is judged as the whole answer (issue #660)@s|the first \${bound} are shown|the first \${total} are shown|'
  '67.3@-@../pi-trim-result.mjs@trim#theTrimIsRecorded@the record of what was cut, so the item cannot say which result a claim was read from (issue #660)@s|      appendFileSync(record, trimRecordLine(tool, total, bound));|      void record;|'
  '67.4@-@../pi-child-events.sh@adapter#theChildIsStartedWithTheResultBound@the word that loads the bound with every child (issue #660)@s|^extension=(-e "$here/pi-trim-result.mjs")$|extension=()|'
  '67.5@-@../pi-child-events.sh@adapter#theChildIsStartedWithTheResultBound@the line that names the trim record beside the child'"'"'s own event stream, so every trim record silently vanishes (issue #660)@s|^  export LOOP_TOOL_RESULT_TRIM_RECORD=.*$|  :|'
  '67.6@-@../pi-trim-result.mjs@trim#aResultUnderTheBoundIsHandedOverWhole@the boundary that hands a result of exactly the bound over whole, so a result that fitted is cut (issue #660)@s|text.length <= bound|text.length < bound|'

  # 68.x — the tail of a run is admitted on the cheapest item it has measured, and the item the run's own deadline
  # cuts is left for the next run instead of being escalated, with the work it left named in its record (issue
  # #674). Measured 2026-10-27: the floor was the median wall time × 1.5 held above
  # `LOOP_ITEM_FLOOR_MINUTES=65`, so a run of 10-15 min skips stopped up to ~50 min before its deadline. One record
  # per invariant: 68.1 makes the floor follow the most expensive measured item again (the old lower bound's
  # effect), 68.2 escalates the item the deadline cut (the guard never holds), 68.3 drops the patch path
  # from the item's record so the report cannot name the work an ended child left, 68.4 stops reading the
  # reviewer's own `LOOP-DEADLINE` (the clock is then read as the turn bound written beside it), 68.5 lets the second
  # pre-screen pass run after a deadline cut, so the report names a decision for the item the clock ended. 68.2 and
  # 68.6 were retired with issue #790: both widened the guard that escalates a block, and the guard is gone — the
  # two causes it excused (the run's own deadline, and a bound) leave a `cut` above the block arm, so the item they
  # excused is recorded by the result the record 82.1 mutates.
  '68.1@-@tools/loop/core/Budget.java@state#floorIsDerivedFromTheFinishedItemsWallTimes@the floor following the cheapest measured item rather than the most expensive one (issue #674, moved to the core by #908)@s|seconds < cheapestSeconds|seconds > cheapestSeconds|'
  '68.3@-@tools/loop/state-item.sh@run#treeOfACapEndedChildIsKeptAsAPatch@the patch path the item'"'"'s record carries, so the report can name the work an ended child left (issue #674)@s|leftover:(if \$lo == "" then null else \$lo end)|leftover:null|'
  '68.4@-@tools/loop/review-arm.sh@run#reviewerEndedAtTheRunsDeadlineIsNotADecision@the reviewer'"'"'s own `LOOP-DEADLINE` read, so the clock the run ended the round with is read as the turn bound run_child wrote beside it, and the reason names the wrong bound (issue #674)@s|^ *reviewer_deadline=.*LOOP-DEADLINE.*$|      reviewer_deadline=""|'
  '68.5@-@tools/loop/run.sh@run#reviewerEndedAtTheRunsDeadlineIsNotADecision@the guard that leaves the queue alone after a deadline cut, so the pass re-excludes the cut item and the report names a decision for it (issue #674)@s|^  if \[ "\$queue_passes" -gt 0 \] && \[ "\$deadline_cut" -eq 0 \] && \[ "\$bound_cut" -eq 0 \]; then$|  if [ "$queue_passes" -gt 0 ]; then|'

  # 69.x — the pre-screen asks the item's text where its fix lands, and the answer is the author's own claim: a
  # line beginning `The fix lands in the submodule` (#314). Measured 2026-10-26 on the adoption run: the path in a
  # body is evidence — the file a dirty tree was seen on — and reading it as the claim parked #309, #310 and #305
  # as submodule patches. The mutation drops the line anchor and matches the phrase anywhere, which is precisely
  # what makes a body that quotes the marker indistinguishable from one that states it.
  '69.1@-@tools/loop/prescreen.sh@prescreen#aQuotedSubmodulePathIsEvidenceNotAClaim@the line anchor that separates the author'"'"'s stated claim from a quoted mention of it (issue #314)@s|grep -q "^\$marker"|grep -qF "$marker"|'

  # 70.x — the loop's `close` verdict records a settled state, and the item it closes may carry the *other*
  # settled value of the profile (a retired entry a fix closes, a fixed item a person retires). Recording a
  # settled state is that verdict's own purpose, exactly as it is `close.sh`'s, so the write names the
  # transition (#684) instead of being refused with exit 3 `status-settled` and leaving the closure half
  # attempted between its two writes (#699). The mutation takes the flag off the closure's own write and leaves
  # the routine writers as they were, so the case's refusal is the guard's and not something else.
  '70.1@-@tools/loop/labels.sh@labels#closeNamesTheSettledTransition@the closure naming the transition its own write makes, so the other settled value is displaced instead of refusing the write (issue #699)@s|^  \[ "\$close_issue" -eq 0 \] \|\| args+=(--displace-settled)$|  : # the closure names no transition|'

  # 71.x — a bound is not larger than the ceiling of the process that started the call (issue #692). Measured twice on
  # 2026-10-28 at `Error: Tool 'ctx_shell' exceeded its timeout of 900000ms.`: the project's own bounds were every one
  # of them above the ceiling, nothing read one, and the children died mid-suite with their work uncommitted. The first
  # mutation removes the suite's clock; the second makes it fire at once, so a ceiling the selection fits inside ends
  # the suite as well; the third removes the gate's clamp, which leaves the step's bound above the caller's ceiling.
  # The last three are the review's own correction (round 1): ending a watcher's *subshell* left the `sleep` it forked
  # standing — one per case and one for the ceiling — so each line that now ends a whole group has a mutation putting it
  # back to the single pid, and the two `driver#` cases count what is left behind (2026-10-29: 1 and 2 processes).
  '71.1@-@tools/loop/tests/loop-selftest.sh@driver#aSuiteEndsInsideTheCeilingItsCallerNamed@the watcher that ends the suite at the ceiling its caller named (issue #692)@s#^if \[ -n "\$ceiling" \]; then$#if false; then#'
  '71.2@-@tools/loop/tests/loop-selftest.sh@driver#aCeilingTheSuiteFitsInsideChangesNothing@the ceiling being a clock rather than an end for every suite that names one (issue #692)@s#^  ( sleep "\$ceiling";#  ( sleep 0;#'
  '71.3@-@gate.sh@gate#theStepBoundIsClampedByTheCeilingTheCallerNamed@the clamp that holds a gate step to the ceiling the caller named (issue #692)@s#^step_max=\$(loop_bound_under_ceiling "\$step_max")$#step_max=$step_max#'
  '71.4@-@tools/loop/tests/loop-selftest.sh@driver#aCeilingTheSuiteFitsInsideChangesNothing@the exit trap ending the ceiling watcher by its group, so a suite that ends inside its ceiling leaves that watcher sleep standing (issue #692)@s#^  loop_end_group "\${ceiling_watch:-}"$#  :#'
  '71.5@-@tools/loop/tests/loop-selftest.sh@driver#aSuiteEndsInsideTheCeilingItsCallerNamed@the exit trap ending a still-running case bound watcher by its group, so a suite the ceiling cut leaves that watcher sleep standing (issue #692)@s#^      loop_end_group "\${case_slot_watch\[\$slot\]:-}"$#      loop_end_pid "${case_slot_watch[$slot]:-}"#'
  '71.6@-@tools/loop/tests/loop-selftest.sh@driver#aCeilingTheSuiteFitsInsideChangesNothing@the case that ended normally swept with the watcher group, so every case of a green suite leaves one sleep standing (issue #692)@s#^  loop_end_group "\${case_slot_watch\[\$slot\]:-}"$#  loop_end_pid "${case_slot_watch[$slot]:-}"#'

  # 72.x — a run's report also says whether the loop is getting better (issue #247): the review round-1 pass rate
  # and the item wall median, minimum and maximum, totalled from the state the report already reads, with the third
  # figure — the landings that reddened `main` — named where it lives rather than read from the tracker. Measured
  # 2026-10-21: a person computed all three by hand from `run.json` and `items/*/reviewer-report-1.md` because no
  # report printed one.
  #
  # Review round 1 refused the first cut of this block, and the finding is why the rate is read from a round's
  # **verdict** and not from its count: `run.sh:1680` sets `review_rounds=$round` before the reviewer runs, so
  # `reviewRounds == 1` covers a passed round 1 and a refused one that then blocked alike — measured on the tree's
  # own state, #16 and #197 are blocked with `reviewRounds: 1` against `VERDICT: FAIL` reports, and #51 carries the
  # same count for a round 1 that was cut at its turn bound. `72.1` is that
  # defect stated as a mutation, so the case that reads the rate notices a numerator taken from the count.
  #
  # One record per invariant: the verdict the numerator is read from (`72.1`, the review's own finding), the middle
  # index a median sits at (`72.2`), the denominator (`72.3`), the two dashes a figure nobody measured prints
  # (`72.4`, `72.5`), the report's own offline-ness (`72.6`), the round that ended without a verdict being named
  # apart (`72.7`), and a state written before the verdict was recorded (`72.8`).
  '72.1@-@tools/loop/report.sh@report#trendFiguresFromState@the numerator read from the round count instead of the round verdict, so a round 1 that refused and then blocked is totalled as a pass — the review round 1 finding of this change (issue #247)@s#select((.v == "PASS" or .v == "NOTES") and .r == 1)#select(.r == 1)#'
  '72.2@-@tools/loop/report.sh@report#trendFiguresFromState@the middle index a median is taken at, so the smallest wall of the run is printed as its median (issue #247)@s#then .\[(length / 2) | floor\]#then .[0]#'
  '72.3@-@tools/loop/report.sh@report#trendFiguresFromState@the denominator of the pass rate, so a round that ended without a verdict is counted as a decided round (issue #247)@s#\[\$it\[\] | select(\(\.v | decided\))\]#[$it[] | select((.v | decided) or (.r >= 1))]#'
  '72.4@-@tools/loop/report.sh@report#noRoundOrWallPrintsDashNotZero@the dash a wall nobody measured prints, replaced by the zero that reads as a measurement (issue #247)@s#if (\$walls | length) == 0 then "- · no item recorded a wall time"#if (\$walls | length) == 0 then "median 0 s (min 0, max 0) · 0 items"#'
  '72.5@-@tools/loop/report.sh@report#noRoundOrWallPrintsDashNotZero@the dash a review rate nobody measured prints, replaced by a `0/0` (issue #247)@s#- · no round of this run ended in a verdict#0/0 first rounds passed#'
  '72.6@-@tools/loop/report.sh@report#landingsAreTheStoredNumber@the report making no tracker read of its own, so the number it says the state stores is fetched (issues #247, #709)@s#^loop_resolve$#loop_resolve\ngh issue list --label broken-main >/dev/null 2>\&1 || true#'
  '72.7@-@tools/loop/report.sh@report#trendFiguresFromState@the bucket a round that ended without a verdict is counted in, so it is silently absent from every figure the line prints (issue #247)@s#\[\$it\[\] | select((.r >= 1) and ((.v | decided) | not))\]#[$it[] | select(false)]#'
  '72.8@-@tools/loop/report.sh@report#noRoundOrWallPrintsDashNotZero@the rule that a state written before the verdict was recorded prints a dash instead of a rate over a count that cannot tell a pass from a refusal (issue #247)@s#\$withVerdict == 0 and#false and#'

  # 73.1 — a round the item turn bound ended has no answer to read (issue #247, review round 2). Measured on item
  # #51: its round 1 ended at the 250-turn bound, its transcript carries `LOOP-TIMEOUT` and no `VERDICT:`, and the
  # run read that silence as a refusal, so the record was `blocked` with `reviewRounds 1` and a rate counted it as
  # a refused round. The branch below records the cut instead, and the case that notices its absence asks what the
  # run own rate says about the item it just cut.
  '73.1@-@tools/loop/review-arm.sh@run#aReviewerEndedAtItsTurnBoundIsNotARefusal@the branch recording a round the item turn bound ended as cut, so the silence of a reviewer that never answered is read as a refusal and buys a rework worker (issue #247)@s#^    if \[ -n "\$reviewer_timeout_line" \]; then$#    if false; then#'
  # 73.2 — the reason a bound-ended round leaves names the bound that ended it and the figure it reached, quoted
  # from the child's own `LOOP-TIMEOUT` line (issue #829). The two arms read that line into a variable and quote it;
  # with that reading replaced by the ambiguous phrase the reason offers both bounds in place of the one that
  # fired — the sentence #753 and #819 carried, whose 200 427 and 200 733 tokens sat above the 200 000 context stop
  # and were named nowhere on the item. The case asks the item's note for the bound, its figure and the key it is
  # recorded in.
  '73.2@-@tools/loop/child.sh@run#aPreGateReviewEndedAtItsBoundNamesIt@the reason a bound-ended round leaves on the item naming the bound it hit and the figure it reached, quoted from the transcript line the child wrote (issue #829)@s#^      pre_gate_timeout_line=\$(report_field "\$pre_gate_report" LOOP-TIMEOUT)$#      pre_gate_timeout_line="one of its spend bounds"#'
  # 74.1/74.2 — the change an item names (`agent-issue-loop`, "A change the item names is handed to its worktree" and
  # "A tier-B item is verified, never planned again"): the copy refuses what the tree does not hold, and the pre-screen
  # refuses a change the readiness checker no longer passes. Each is the one line that decides its refusal.
  '74.1@-@tools/loop/worktree.sh@worktree#aMissingChangeRefusesTheItem@the refusal of a change the tree does not hold, replaced by an empty change directory@s|^  if \[ ! -d "\$src" \]; then$|  if false; then|'
  '74.2@-@tools/loop/prescreen.sh@prescreen#aChangeThatIsNoLongerReadyIsRefused@the tier-B refusal decided on the readiness checker verdict@s|^          if \[ "\$readiness_status" -ne 0 \] .*$|          if false; then|'
  # 75.x — the shaping inbox (capability `shaping-inbox`): the label a run writes beside its hold when its verdict
  # was that a person must reshape the item, the list that decides which verdicts do, and the state write that takes
  # the label off. Each is one line, and the case that owns it asks the tracker what the item carries afterwards.
  '75.1@-@tools/loop/labels.sh@run#aShapingVerdictWritesTheLabel@the shaping label written in the same call as the hold, so the item is never held and nameless to the queue that exists for it (capability `shaping-inbox`)@s%^  add_labels+=("\$shaping_label")$%  : # the mutation leaves the item held and nameless%'
  '75.2@-@tools/loop/lib.sh@run#aVerdictOutsideTheListWritesNoLabel@the question `roles.shapingVerdicts` answers — whether a verdict is a shaping verdict — so every hold would carry the shaping label (capability `shaping-inbox`, D2)@s%^    \[ "\$named" = "\$verdict" \] && return 0$%    return 0%'
  '75.3@-@../issues/update.sh@labels#closeRemovesTheShapingLabel@the state write that takes the shaping label off the item whose outcome it records, so nothing ever leaves the inbox (capability `shaping-inbox`, D4)@s%^  if \[ -n "\$shaping_label" \] && grep -Fxq -- "\$shaping_label" <<< "\$labels_now"; then$%  if false; then%'

  # 76.1 — the gate ends the child that ran it, and a fresh child writes the archive (issue #744). Measured on the
  # archive 2026-11-02 (`python3 tools/loop-spend.py`): 1.43 B of the 1.83 B tokens of the 274 sessions that ran a gate
  # were charged after the first `LOOP-GATE` line. The condition below is the one line that decides whether the tail
  # child exists at all, so a tail made unreachable puts the item's whole derivation back into the archive phase — and
  # the case that owns it counts the children (`run#childUsageIsRecordedPerItem`), which one child cannot satisfy.
  '76.1@-@tools/loop/run.sh@run#childUsageIsRecordedPerItem@the tail child the gate line starts, and the item spend as the sum of two children (issue #744)@s|^  if \[ -z "\$pre_gate_refusal" \] \&\& \[ -z "\$empty_tree_reading" \] \&\& \[ -z "\$phase_failure" \] \&\& \[ "\$gate_exit" -eq 0 \] \&\& \[ "\$gate_write_decides" -eq 0 \] \&\&$|  if [ -z "$pre_gate_refusal" ] \&\& [ "$gate_exit" -eq 0 ] \&\& [ "$gate_write_decides" -eq 99 ] \&\&|'
  # 76.2 — the arm that records a red gate as the tail reported it (issue #744, review round 1). Without it the item
  # falls to "no archived change appears in the run's diff", which is the opposite of what the tail said and drops the
  # gate's own numbers; the case asks the reason for the gate's line and for the absence of that sentence.
  '76.2@-@tools/loop/run.sh@run#aRedGateIsBlockedByTheTail@the outcome arm that takes a blocked verdict as the tail reported it, with the gate line (issue #744)@s|^  elif \[ "\$verdict_claim" = "blocked" \]; then$|  elif false; then|'
  # 77.1 is the role-scoped command a project records instead of one command for every child. The head of the line
  # `run_child` resolves is the resolution itself: with it gone every child is back on `LOOP_AGENT_CMD`, which is the
  # shape before the key existed — so the case that names the invariant must see the reviewer's child move.
  '77.1@-@tools/loop/child.sh@state#aRolesOwnCommandStartsOnlyThatRolesChild@the role-scoped agent command that lets one role run on a command of its own@s#^  if \[ -n "\$.*then child_cmd="\$role_cmd"; fi$#  : the mutation keeps every child on the project command#'
  # 77.2 is the chain that resolution is read through (issue #821): a role's own key, the key of the role it belongs to,
  # then the project's one — with the item's class refining the role it is spelled after. The candidate walk that
  # returns the first recorded key is the chain; with it gone every child is back on `LOOP_AGENT_CMD`, which is what the
  # case's first assertion measures (the round before the gate is started on the reviewer's key it inherits).
  '77.2@-@tools/loop/core/AgentCommand.java@state#aRolesChildInheritsTheCommandOfTheRoleItBelongsTo@the hyphen cut that gives a role the key of its head role rather than the project key (issue #821, re-pointed for issue #1133: the shell loop this record named is gone, the chain it walked is here)@s#return hyphen < 0 ? role : role.substring(0, hyphen);#return role;#'

  # 78.x — a run reports the shape it spent its budget in, and names an item below the recorded floor (issue #757).
  # Measured over the archive: 36 825 tool calls in 33 183 turns, 1.11 per turn, at 78 k tokens a turn and 97 % cache
  # read — one call per turn is a chain in which every turn re-reads the whole conversation. Two sites in the report
  # (the trend floor and the table column) and one in the state (the counts the ratio is derived from), each with
  # the case `report#anItemBelowTheCallsPerTurnFloorIsNamed`.
  '78.1@-@tools/loop/report.sh@report#anItemBelowTheCallsPerTurnFloorIsNamed@the trend naming the items below the recorded calls-per-turn floor, so a chain of single-call turns is never flagged (issue #757)@s|select(\.r < \$floor)|select(false)|'
  '78.2@-@tools/loop/state-readers.sh@report#anItemBelowTheCallsPerTurnFloorIsNamed@the table column that prints the per-item calls per turn (issue #757)@s|if \$calls == null or \$turns == null or \$turns == 0 then "-"|if true then "-"|'
  '78.3@-@tools/loop/core/Spend.java@report#anItemBelowTheCallsPerTurnFloorIsNamed@the calls an item event stream records, so the ratio has nothing to be derived from (issue #757)@s#field(out, "calls", turnEnds > 0 ? calls : null);#field(out, "calls", null);#'
  '78.4@-@tools/loop/report.sh@report#anItemBelowTheCallsPerTurnFloorIsNamed@the dash a state written before the two counts existed prints, replaced by a reason that names a run of items answering without a tool (issue #757)@s|select(.metrics.tokens != null)|select(false)|'

  # 79.x — the diff is reviewed before the item's gate, and a fresh child runs the one gate (issue #758). Measured on
  # the loop's archive (2026-11-03, 227 items): 1 581 of 2 591 Mtok — 61 % — is spent after the item's first gate, and
  # 117 child sessions ran the gate three times or more, because a finding a reader could have made from the diff alone
  # was paid for by a gate it did not need and then by a full rework pass. Four sites, each with the case that owns the
  # shape: which section the change child's prompt is handed, the block that runs the round and the gate child at all,
  # the hand-off of the findings to that child, and the outcome arm a round the run cut records.
  '79.1@-@tools/loop/child.sh@run#thePreGateReviewRunsBeforeTheGate@the section `worker.md` is handed, so the change child is told which end its session has (issue #758)@s|^  if \[ "\${1:-off}" = on \]; then cat "\$LOOP_DIR/prompts/gate-deferred.md"; else cat "\$LOOP_DIR/prompts/gate-own.md"; fi$|  if false; then cat "$LOOP_DIR/prompts/gate-deferred.md"; else cat "$LOOP_DIR/prompts/gate-own.md"; fi|'
  '79.2@-@tools/loop/run.sh@run#thePreGateReviewRunsBeforeTheGate@the block that reads the diff before the gate and starts the child that runs it (issue #758)@s|^  if \[ "\$pre_gate" = on \] \&\& \[ "\$worker_exit" -eq 0 \] \&\& \[ "\$worker_write_decides" -eq 0 \]; then$|  if false; then|'
  '79.3@-@tools/loop/child.sh@run#thePreGateReviewRunsBeforeTheGate@the findings the refuting round wrote, handed to the child that runs the gate (issue #758; the reading moved to the verdict reader with issue #793)@s|^      if \[ "\$pre_gate_verdict" = FAIL \] && \[ -n "\$blocking" \] && \[ "\$blocking" -gt 0 \]; then$|      if false; then|'
  '79.4@-@tools/loop/run.sh@run#aPreGateReviewEndedAtItsBoundNamesIt@the outcome arm a bound the run enforces records on a round it cut, so a round the deadline or a spend bound ended is left for the next run instead of closing (issues #758, #953; the case moved when a transport cut stopped taking this arm)@s|^  if \[ -n "\$pre_gate_refusal" \]; then$|  if false; then|'
  # 953.1 — a round the transport cut twice answered nothing and refuses nothing (issue #953). The round before the gate
  # is advisory: it hands findings to the child that runs the gate and is not a round of the review budget, so an answer
  # that never arrived cannot end the item. The record puts back the refusal the branch wrote before this rule landed,
  # which is the shape the run of 2026-11-17T10:58Z ended two items on (#916, #917 — a reviewer that answered with a
  # question, a byte-identical retry, and 20.4 Mtok handed to a person), so the case that owns the new answer fails.
  '953.1@-@tools/loop/child.sh@run#aPreGateReviewCutTwiceIsUnansweredAndTheGateDecides@the arm that records a round the transport cut twice as `unanswered` and lets the gate child decide the item, so a question the run can never answer refuses an item whose gate was never started (issue #953)@s|^          pre_gate_unanswered=1$|          pre_gate_refusal="the pre-gate reviewer answered nothing twice — no reviewer refused this change"|'

  # 80.x — a round the run's own bound ended is recorded `cut`, not `blocked` (issue #785). Measured 2026-11-05: #780
  # had a tail that wrote `LOOP-VERDICT: closed`, a gate of `tests=460 failures=0`, an archived change and three
  # commits on its branch, and its review round 1 was ended at the turn bound after 53 turns — the item was recorded
  # `blocked`, escalated to a person and counted towards the run's two-blocked stop, as #783, #767 and #763 were the
  # same day. Three sites, each with the case that owns the shape: the result the cut arm writes, the cut that is
  # written on the branch so the round is not read as one nobody answered, and the queue's second pass the run skips
  # after a cut, which would re-exclude the item whose branch the cut child had just made.
  '80.3@-@tools/loop/run.sh@run#aReviewerEndedAtItsTurnBoundIsNotARefusal@the guard that skips the queue second pass after a bound cut an item the run just worked (issue #785)@s|^  if \[ "\$queue_passes" -gt 0 \] && \[ "\$deadline_cut" -eq 0 \] && \[ "\$bound_cut" -eq 0 \]; then$|  if [ "$queue_passes" -gt 0 ]; then|'
  # 81.x — a block the run's own bound caused is no refusal (issue #786): the mechanism itself (81.1) and the streak
  # `next` stops a run on (81.2). The third site — the escalation such a block no longer writes — is gone with the
  # guard 68.6 used to own: a bound-ended item leaves a `cut` and never reaches the block arm (issue #790), and
  # `run#childPastItsTurnBoundIsCut` asserts the same absence through the label stub's record. Measured 2026-11-05:
  # five of six runs stopped on the streak with 758 of 3 211 budgeted minutes used, and the first run carrying the
  # per-role turn bounds ended after 156 of its 480 minutes with three of six items ended at exactly 110 turns.
  '81.1@-@tools/loop/run.sh@run#childPastItsTurnBoundIsCut@the mechanism a bound-ended item records, so a bound reads as a refusal (issue #786)@s|^      stop_reason="bound"$|      : # the mutation records no mechanism|'
  '81.2@-@tools/loop/core/Budget.java@state#aBlockAtTheRunsBoundIsNoRefusal@the streak read from refusals only, so two bound blocks stop a run whose queue and clock are untouched (issue #786, moved to the core by #908)@s#!"blocked".equals(result) || "bound".equals(stopReason)#!"blocked".equals(result)#'
  # 982.1 — the verdict the streak reads (issue #982). Without the clause, an item the tracker never answered for
  # sits in the streak exactly as a refusal about the tree does, so an API outage ends a run whose items are all free.
  '982.1@-@tools/loop/core/Budget.java@state#anUnreadableTrackerIsNoRefusal@the verdict the streak reads, so a block no child ever started sits in it exactly as a refusal about the tree does (issue #982)@s# || "unreadable".equals(verdict)##'

  # 82.x — a wait whose writer vanished ends on that fact, not on a clock (issue #795). Measured 2026-11-06: a run
  # started at 06:27:14Z was reparented to `systemd --user` when the session that owned it died, and it sat in the
  # poll for its child's completion record with a single `sleep 0.05`, its lock still held and item #793 still
  # `agent/in-progress`; found 17 minutes in, and the child cap would have ended the wait at 45 minutes with an item
  # blocked for a dead child. The mutation drops the liveness reading, so the case sees the wait the tree's poll was
  # — ended by a clock 3 600 s away — and nothing else changes: the record and every clock are untouched.
  '82.1@-@tools/loop/child.sh@run#aVanishedWriterEndsTheWait@the liveness of the subshell that writes the child record, so a writer that vanished is waited for until a clock (issue #795)@s|^    if \[ ! -e "\$status_file" \] && ! kill -0 "\$child" 2>/dev/null; then$|    if false; then|'
  # 83.x — a closing block a reviewer fenced as inline code is a complete answer (issue #793). Measured 2026-11-06 on
  # item #788: both of its pre-gate reports ended `LOOP-BLOCKING: 3` then `VERDICT: FAIL`, each line wrapped in
  # backticks and the file ending on the adapter's newline, and the run read two complete refusals as answers the
  # transport had cut. Without the un-fencing, the same report is a cut answer again.
  '83.1@-@tools/loop/evidence.sh@run#aFencedClosingBlockIsACompleteAnswer@the fence taken off a closing line before the report is judged complete (issue #793)@s#^  report_lines "\$1" | grep -qE "\$2" 2>/dev/null$#  grep -qE "\$2" "\$1" 2>/dev/null#'
  '84.1@-@tools/loop/gate.sh@gate#theDeclarationCaseIsOwedFirst@the cheap step the gate owes before its suites and its build, so a declaration one path token short is found at the end of the gate again (issue #792)@s|^owe_pairs first "\$first_steps"$|: # the mutation leaves the cheap step to the end|'

  # 85.x — the suite states what it cost (issue #782). Measured 2026-11-06 in the change root: `tools/loop/tests/loop-selftest.sh
  # --list` declares 326 cases, and each addition to that set was reviewed for what it asserts and by nobody for what
  # it costs, because the summary named the count, the JDK and the selection and nothing about time. Two sites: the
  # per-group time a case's end is charged to, and the `--times` gate that keeps the figure off a `PASS` line two
  # callers parse.
  '85.1@-@tools/loop/tests/loop-selftest.sh@driver#theSummaryNamesWhatEachGroupCost@the group figure a finished case is charged to, so the summary states a measured time and not a constant (issue #782)@s|^  group_ms\[\$case_group\]=\$(( \${group_ms\[\$case_group\]:-0} + elapsed ))$|  group_ms[$case_group]=0|'
  '85.2@-@tools/loop/tests/loop-selftest.sh@driver#theTimesFigureIsAskedForNotAssumed@the gate that keeps the per-case figure off a `PASS` line nobody asked for it on (issue #782)@s|^      if \[ "\$times" -eq 1 \]; then$|      if [ 1 -eq 1 ]; then|'

  # 86.x — an adoption the tree refuses is work, not the owner's decision (issue #794). Measured 2026-11-06 on #760:
  # the pre-screen excluded an item whose branch `branch-state` read `adoptable` the whole time, the adoption had
  # failed because the project tree was not clean, and the run escalated the item with the pre-screen's reason —
  # 12 h after its owner had answered the only question it had. The mutation drops the record the exclusion loop
  # writes, so the refusal is back to a line on the terminal and the item is back to a spent decision slot.
  '86.1@-@tools/loop/leftovers.sh@run#anAdoptionLandsOverADifferenceItCannotPlace@the adoption of an admissible branch recorded beside the exclusion, so a merge the tree refused is work and not the owner.s decision (issue #794)@s|^    loop_state adoption-refused "\$issue" --reason "\$adoption_refusal" >/dev/null \|\|$|    true \|\||'
  # 1540.x — a branch whose replay onto the base conflicts is set aside as a leftover (issue #1540). Measured
  # 2026-12-20: 40 items were escalated again on every start because the conflicting branch stayed under its
  # `fix/issue-` name and was replayed again. The mutation stops the refusal from matching the replay, so the
  # branch stays under its `fix/issue-` name and the next start is offered the same conflict.
  '1540.1@-@tools/loop/leftovers.sh@land#aReplayRefusalSetsTheBranchAside@the replay refusal sets the branch aside so the next pre-screen cannot offer it again (issue #1540)@s|^      \*replaying\*)$|      *never-matches*)|'
  # 87.x — a child has a search tool that runs (issue #796). Measured 2026-11-06 by `evidence/ctx-grep-census.py` over
  # this run archive: 282 of 482 `ctx_grep` calls answered `zsh:1: command not found: rg` (125 of 252 item directories),
  # while the binary sits in the agent's own bin directory — and the recipe every phase prompt and every guideline
  # header named for a document's section list, `grep -n '^## '`, is refused by the policy the same adapter loads, so
  # the child was given one call it could not make and one tool that does not run. One record per invariant: the
  # directory on the child's PATH, the scope that makes the wrapper answer one document, the first line that names what
  # was walked, the refusal that keeps a scope inside the tree, and the two documents that name the recipe.
  '87.1@-@../pi-child-events.sh@adapter#theChildIsStartedWithItsToolDirectoryOnPath@the agent'"'"'s own tool directory prepended to the child'"'"'s PATH, so a run started without it hands every worker no `rg` — the binary `ctx_grep` and the agent'"'"'s own subprocesses look for (issue #796)@s|^    \*) export PATH="\$agent_bin:.*$|    *) :|'
  '87.2@-@../look.sh@look#aPathScopesTheWalkToIt@the scope that answers one document'"'"'s section list instead of every document'"'"'s headings (issue #796)@s|^  target=\${scope%/}$|  target=.|'
  '87.3@-@tools/loop/prompts/worker.md@prompt#thePhasePromptsCarryTheirOwnRoute@the call every phase prompt names for a document'"'"'s section list, so the recipe a child is handed is the shell search its own policy refuses (issue #796)@s|tools/look.sh .\^## . --path|grep -n '"'"'^## '"'"'|'
  '87.4@-@../../AGENTS.md@prompt#thePhasePromptsCarryTheirOwnRoute@the call the document map names for a section list, so the prompts route a child into the same refused recipe one document further on (issue #796)@s|the complete section list of any file is `tools/look.sh .\^## . --path guidelines/<file>.md`|the complete section list of any file is `grep -n '"'"'^## '"'"' guidelines/<file>.md`|'
  '87.5@-@../look.sh@look#aPathScopesTheWalkToIt@the first line naming what the walk covered, so a scoped answer reads as a tree-wide one (issue #796)@s|^  where="\$root/\$target"$|  where="$root"|'
  '87.6@-@../look.sh@look#aPathScopesTheWalkToIt@the refusal that keeps a scope inside the tree, so `--path ../outside.md` reads the tree'"'"'s parent (issue #796)@s|^    \*/\.\./\*) printf |    */../*) : # |'
  '88.1@-@tools/loop/lib.sh@worktree#aSetAsideBranchWhosePatchesLandedIsRemoved@the set-aside namespace among the branches a sweep enumerates, so a branch the run set aside is invisible to both removal paths again (issue #803)@s|loop/leftover/\*|loop/leftover-never/\*|'

  # 256.x — the report splits a run's spend where it was spent (issue #759). Measured over 227 items (2026-11-03):
  # 89.6 h spent, model 30.1 h, the loop's gate 35.1 h and the loop's own self-tests 11.6 h, and 1 581 of 2 591 Mtok
  # (61 %) spent after the item's first gate — three splits no report carried, readable only by summing the raw
  # event streams by hand. Three sites, one recording and two lines: the phase figures the state records, the gate
  # bucket the trend totals, and the numerator of the share after the first gate.
  '256.1@-@tools/loop/core/Spend.java@report#theSpendIsSplitByPhaseRoleAndGate@the phase split the stream records, so no phase the trend totals has a duration (issue #759)@s#field(out, "phases", (modelMs + gateMs + otherMs) == 0 ? null : phasesOf(modelMs, gateMs, otherMs));#field(out, "phases", null);#'
  '256.2@-@tools/loop/report.sh@report#theSpendIsSplitByPhaseRoleAndGate@the gate bucket the trend totals, so the phase that costs the most is printed as one that cost nothing (issue #759)@s#{n: "gate", ms: (\[$phs\[\].gateMs\] | add)}#{n: "gate", ms: 0}#'
  '256.3@-@tools/loop/report.sh@report#theSpendIsSplitByPhaseRoleAndGate@the numerator of the share spent after an item first gate, pinned to a constant so every run reads as fully after its gate (issue #759)@s#(((\$a / \$tot) \* 100)#((1 \* 100)#'

  # 258.x — every phase prompt names the cut a read result can arrive with (issue #818). Measured 2026-11-07 by the
  # reviewer-model probe over one 441 334 B / 6 639-line diff: the read tool caps one result at ~2 000 lines / 50 kB
  # (`docs/2026-11-07-reviewer-model-analysis.md:47`), so the diff must be paged, and of seven children one answered
  # the diff's last line byte-exact. The bound is applied by `tools/pi-trim-result.mjs` and was named nowhere a child
  # reads it. One record for the prompt the item names — the reviewer's, whose report is a claim about the text it read.
  '258.1@-@tools/loop/prompts/reviewer.md@prompt#thePhasePromptsCarryTheirOwnRoute@the sentence that names the marker a cut read carries, so a reviewer that holds a window grades it as the file (issue #818)@s#LOOP-TRIMMED#LOOP-WINDOW#'

  # 1007.x — the block that refuses a shell tree search stops handing its alternative back (issue #1007). Measured over
  # `.pi/issue-loop/items` (47 items, 9 811 read-verb calls): the calls aimed at the child's own prompt are 675 (6.9 %)
  # for 2 332 026 characters at 3 447 per call — the archive's most expensive class per call, against `ctx_read`'s
  # 1.5 k — because the block named `sed -n 'N,Mp'` beside the tools and the notice a cut result carries repeated it.
  # Four records: the bullet, the notice the module emits, one skeleton that quotes it, and the guideline section the
  # bullet renders.
  '1007.1@-@tools/loop/prompts/worker.md@prompt#thePhasePromptNamesWhatItsShellRefuses@the range the block hands the child, so the shell read it refuses comes back beside the tool that answers the same question (issue #1007)@s|not a shell call|or a shell call: sed -n '"'"'N,Mp'"'"'|'
  '1007.2@-@../pi-trim-result.mjs@prompt#thePhasePromptNamesWhatItsShellRefuses@the call the notice hands the child for the rest of a cut result, so the notice a child reads offers the shell read its prompt refuses (issue #1007)@s|the first \${bound} are shown|the first \${bound} are shown, or sed -n '"'"'N,Mp'"'"'|'
  '1007.3@-@tools/loop/prompts/reviewer.md@prompt#thePhasePromptNamesWhatItsShellRefuses@the sentence that quotes the notice, so the reviewer'"'"'s copy of it offers the shell read the notice stopped naming (issue #1007)@s#(ctx_read mode="lines:N-M")\]`#(ctx_read mode="lines:N-M", or sed -n '"'"'N,Mp'"'"')]`#'
  '1007.4@-@../../guidelines/BuildGate.md@prompt#thePhasePromptNamesWhatItsShellRefuses@the sentence of the guideline section the block renders, so the guideline section the block renders still answers a range with the shell read the prompt refuses (issue #1007)@s|A range of a known file is that tool|A range of a known file is `sed -n`|'

  # 89.x — an item's kept stream is bounded and reported (issue #802). Measured 2026-11-06 over this archive: 254 event
  # streams held 3 483 MiB (p50 11.84, p90 29.88, max 63.47 MiB), and no cleanup arm named the 3 563 MiB of item
  # directories. Four invariants: the writer rotates at its bound, the turn count survives a rotation, the report's age
  # gate, and the report's reading of whether an issue still cites the directory.
  '89.1@-@../pi-child-events.sh@adapter#theKeptStreamIsBoundedAndItsRotationIsRecorded@the bound the writer rotates at, so the stream of every item is appended for its whole life again (issue #802)@s#^          \[ "$kept_bytes" -le "$events_bound" \] || rotate_events "$events"$#          :#'
  '89.2@-@tools/loop/child.sh@run#aRotatedStreamStillCountsTheTurnsItDropped@the turns a rotated stream records added to the ones it still holds, so a child bound falls back to zero whenever the writer rotates (issue #802)@s#"$(( n + r ))"#"$n"#'
  '89.3@-@tools/loop/loop-clean.sh@clean#reportsAnAgedItemDirectory@the age gate that keeps an item directory an open issue may still cite, so a directory written a minute ago is released (issue #802)@s#-mmin -$(( archive_days \* 1440 ))#-mmin -0#'
  '89.4@-@tools/loop/loop-clean.sh@clean#reportsAnAgedItemDirectory@the run state reading of a landed and closed item, so a landed item is released whatever its issue still cites (issue #802)@s#(.metrics.closed // "no") == "yes"#(true)#'
  # 90.1 — the start-time pre-flight refuses a project tree that carries uncommitted work, because the landing step
  # merges into that tree and both of its merges refuse dirt there (issue #798). Without the guard the refusal arrives
  # after the item's whole budget and its gate: measured over this loop's archive, four items were recorded
  # `unmergeable` for it (#668, #675, #769, #782), and #782's two files cost one run and two items. The sed removes the
  # guard alone, so the case this record names fails on the exit it expects and on the paths nothing printed.
  '90.1@-@tools/loop/run.sh@run#aDirtyProjectTreeIsKeptAsAPatchAndTheRunGoesOn@the refusal of a run whose project tree carries uncommitted work, so the landing step refuses it after the item and its gate (issue #798)@s|^if \[ -n "\$project_dirt" \]; then$|if false; then|'
  # 91.1 is issue #797's invariant: the empty tree read at the diff, before the child that would run the gate. Without
  # it the run commits the change child's nothing, starts the tail anyway, and reads its own "could not start" stop on
  # the tail's empty answer — the item is not even recorded, and the gate phase the reading would have refused is what
  # eight records over the archive paid for (2026-10-23 #260 at 1 915 s, 2026-10-27 #319 at 1 422 s, 2026-11-03 #721 at
  # 916 s). The sed removes the reading alone: the outcome block's arm 9.5 owns still blocks the item, so the case this
  # record names fails on the children it asserts nobody started.
  '91.1@-@tools/loop/child.sh@run#anEmptyTreeIsRefusedBeforeTheGateChild@the reading that refuses an empty tree before the child that would run the gate, so nothing follows a child that committed nothing (issue #797)@s|^    if \[ "$head_now" = "$base" \]; then|    if false; then|'

  # 92.x — a phase the run's own bound ended is recorded `cut`, not `blocked` (issue #790): #786 recorded the
  # mechanism and left the result a block, so the item's own child is the arm the rule did not reach while the
  # review round was already cut (#785). The result (92.1), the mechanism kept beside it (92.2) and the same rule at
  # the second commit site — the rework worker of a refusing round (92.3). Measured
  # 2026-11-05: #788, #778 and #759 each carried `result: blocked` with `stopReason: bound`, a 4–6 k-line
  # `leftover-from-killed-run.patch`, and a note naming the turn bound the run itself had enforced. The ids
  # 85.x–91.x are taken on the base by #782, #794, #796, #803, #802 and #797.
  '92.1@-@tools/loop/run.sh@run#childPastItsTurnBoundIsCut@the result a bound-ended child records, so the item is read as a refusal the run'"'"'s own bound never measured (issues #786, #790)@s|^  if \[ "\$pre_gate_cut" -eq 1 \] \|\| \[ "\$stop_reason" = bound \]; then$|  if [ "$pre_gate_cut" -eq 1 ]; then|'
  '92.2@-@tools/loop/run.sh@run#childPastItsTurnBoundIsCut@the mechanism a cut keeps beside its result, so the spend of the bound that ended the phase is totalled under no name (issue #790)@s|^      \[ "\$cut_delivery" -eq 1 \] \|\| cut_write_args=(--stop-reason "\$cut_class" |      [ "$cut_delivery" -eq 1 ] \|\| cut_write_args=(--stop-reason "" |'
  '92.3@-@tools/loop/run.sh@run#treeOfACapEndedReworkOfARefusingRoundIsNotCommitted@the result a rework worker the bound ends records, so the item is read as a refusal the run'"'"'s own bound never measured (issue #790)@s|^        stop_reason="bound"$|        stop_reason=""|'

  # 93.x — a child pays for the full gate only the number of times the profile records (issue #756). Measured
  # 2026-11-03 over the archive's 227 items and 558 child sessions: the gate was started 910 times and spent 35.1 h,
  # 60 % of all tool wall clock, and 117 of the 245 sessions that ran it at all (48 %) ran it three or more times. The
  # mutation drops the comparison the refusal hangs on, so a third full run in one child is measured again.
  '93.1@-@tools/loop/gate.sh@gate#aThirdFullRunInOneSessionIsRefused@the refusal of a full gate run past the number the profile records, so a child cannot pay for the same suites three times (issue #756)@s|^    if \[ "\$count" -ge "\$runs_max" \]; then$|    if false; then|'

  # 94.x — a rework worker the run's own bound ended leaves a record on its branch, not a question for a person
  # (issue #817). #788 wrote `cut`/`bound` on the item and nothing on the branch, so `carried_review_state` read the
  # reviewer's own refusal as the branch's highest round and the next pre-screen named a phase the run had ended
  # itself `agent/needs-decision`. The sibling record 80.2 quotes the reviewer's cut (`"\$1" cut >&2`) and cannot
  # reach a line that ends `"\$1" rework-cut`, so this one site is the record the guard that writes it owes.
  '94.1@-@tools/loop/run.sh@run#treeOfACapEndedReworkOfARefusingRoundIsNotCommitted@the rework record written on the branch, so a later pre-screen reads the phase the run ended as work instead of a question its owner owes an answer to (issue #817)@s|^        record_rework_cut "\$round"$|        : # the mutation leaves the rework cut recorded nowhere|'
  # 95.x — the bounds an item's numbers are read against travel with the numbers (issue #815). The state named the
  # budget and the review rounds and nothing of the bound its children's tool results were cut at, so a run made at
  # another `LOOP_TOOL_RESULT_MAX_CHARS` — the one experiment #791's 200 104-token cut asks for — left a record whose
  # figures nobody could read back as that bound's. The record writes the value it read from the configuration; the
  # mutation writes a number no configuration holds.
  '95.1@-@tools/loop/state-run.sh@state#theRecordNamesTheBoundsItsNumbersWereMeasuredAgainst@the character bound the run recorded for every tool result it cut, so a run at another bound is a record a reader can tell apart (issue #815)@s|--argjson toolResultMaxChars "\$tool_result_max"|--argjson toolResultMaxChars 0|'

  # 96.x — a run reports the reads its sessions repeated (issue #814). The worker prompt has stated the rule since
  # #246 and nothing counted it: #798 repeated 49 of 79 file reads and #791 30 of 55, and no report line could be
  # quoted either way, so the rule and the seam that caps it (#685) read the same as a child that ignores both. The
  # state records the count, the characters and the base it is a share of; the report prints them and names the worst
  # item. Both halves carry the case `report#anItemRecordsItsRepeatReads`.
  '96.1@-@tools/loop/core/Spend.java@report#anItemRecordsItsRepeatReads@the count of reads a session repeated, so an item that reopens a path it already read is a record a report can show (issue #814)@s#field(out, "dupReads", reads > 0 ? dupReads : null);#field(out, "dupReads", null);#'
  # …and since #831 the line says which of those characters the child ever saw: the rule writes what it withheld
  # (`state.sh` reads it, `96.2` mutates the report half) and `96.3` mutates the record the rule writes, which is the
  # only place the volume is known at all.
  '96.2@-@tools/loop/report.sh@report#anItemRecordsItsRepeatReads@the characters the repeat rule withheld of the run repeats, so the trend calls the raw repeat volume re-injected again and a figure the child never saw reads as one it did (issue #831)@s| withheld by the repeat rule| re-injected|'
  '96.3@-@../pi-trim-result.mjs@repeat#aRepeatIsRecordedAsWhatItWithheld@the line that records what the repeat rule withheld, so an item that repeats a path leaves no record of the volume the child was not handed and the report calls the raw result re-injected (issue #831)@s|appendFileSync(record, repeatRecordLine(tool, text.length, notice.length));|void 0;|'
  # …and since #866 the volume carries its denominator: the share of the repeat results is what says whether the rule
  # agreed with the reads it saw, and the report that prints the volume alone leaves the figure it sits beside reading
  # as waste and the withheld volume as a number nothing accounts for.
  '96.4@-@tools/loop/report.sh@report#anItemRecordsItsRepeatReads@the withheld volume as a share of the repeat results, so the trend prints two volumes three clauses apart and a rule that withheld almost nothing reads the same as one that met nothing to withhold (issue #866)@s|% of the repeat results|of the repeat results|'
  # …and the share is no bound on itself: the ledger counts what the item's children withheld and `dupChars` counts a
  # repeat within one session, so the gate child re-reading a path its worker read is withheld and is no repeat result.
  # The share above 100 % is what that fact prints as; a clamp to 100 % reads like the sane thing to print and says the
  # rule withheld no more than the repeats it met, which every share of 66.7 % lets pass.
  '96.5@-@tools/loop/report.sh@report#anItemRecordsItsRepeatReads@the share cut at 100 %, so a withheld volume larger than the repeat results it is a share of prints as one that fit inside them and the requirement that it may read above 100 % is asserted by nothing (issue #866)@s#(($ws [*] 1000) / $tc) | round#(if ((($ws * 1000) / $tc) | round) > 1000 then 1000 else (($ws * 1000) / $tc) | round end)#'

  # 858.x — the repeat rule's ledger is the item's, not the child's (issue #858). The hook kept it in a `Map` that lives
  # as long as one child process, so an item split at its gate handed its gate child, whole, every path its worker had
  # already paid for: measured on the run of 2026-11-11T11:37:08Z the rule withheld 1 370 of the 486 700 characters the
  # items' repeat results carried (0.3 %), and the two items that read most were #848 (31 of 83 reads) and #849 (27 of 77).
  # Four lines carry it — the ledger the environment names, the session the one line names, and the adapter that names both
  # for every child of the item (two lines, one case) — and the report's clause is the fifth: once the ledger spans the
  # children, the withheld figure is no share of `dupChars`, so the trend prints it as the rule's own volume.
  #
  # 858.5 and 858.6 are the **hook's** own two lines, which the CLI's cases never reach: the hook opens the item's ledger
  # when the extension is loaded and writes it back after every read, and the CLI reads and writes a ledger of its own.
  # 858.5 addresses the hook's load alone (the CLI's own line carries the same text, so the range stops at the first
  # occurrence), and 858.6 the hook's write.
  '858.1@-@../pi-trim-result.mjs@repeat#anItemsLedgerSpansItsChildren@the ledger the environment names for the item, so a second child of the item meets every earlier read as a first read and is handed text its worker already paid for (issue #858)@s|^  let ledgerFile = process\.env\.LOOP_TOOL_RESULT_LEDGER .*$|  let ledgerFile = "";|'
  '858.2@-@../pi-trim-result.mjs@repeat#anItemsLedgerSpansItsChildren@the session the one line names, so a repeat of an item reads as this child’s own read and a reader cannot tell which child was handed the text (issue #858)@s|^  const reader = session ? .*$|  const reader = "of this session";|'
  '858.3@-@../pi-child-events.sh@adapter#theChildIsStartedWithTheItemsLedger@the ledger named beside the item’s event stream, so every child of the item keeps a ledger of its own and the rule is one child deep again (issue #858)@s|^  export LOOP_TOOL_RESULT_LEDGER=.*$|  : # the mutation names the item ledger nowhere|'
  '858.4@-@../pi-child-events.sh@adapter#theChildIsStartedWithTheItemsLedger@the session a child is named by, so a repeat of the item carries a line that cannot say which child read the path (issue #858)@s|^export LOOP_CHILD_SESSION=.*$|export LOOP_CHILD_SESSION=""|'
  '858.5@-@../pi-trim-result.mjs@repeat#theHookWritesTheItemsLedger@the hook opening the item’s ledger, so the child that follows the worker meets every earlier read as a first read and is handed the text its worker already paid for (issue #858)@0,/^  const ledger = ledgerFile ? readLedger(ledgerFile) : new Map();$/s|^  const ledger = ledgerFile ? readLedger(ledgerFile) : new Map();$|  const ledger = new Map();|'
  '858.6@-@../pi-trim-result.mjs@repeat#theHookWritesTheItemsLedger@the hook writing back what the item read, so the ledger the adapter names stays empty and the child that follows meets every read as a first read (issue #858)@s|^      if (bound && read.path && ledgerFile) writeLedger(ledgerFile, ledger);$|      if (read.path \&\& ledgerFile) writeLedger(ledgerFile + ".mutation", ledger);|'

  # 886.x — the read that follows the session's own edit is its head, not the file (issue #886). The repeat rule's
  # sha-difference branch returned the whole text, so a verification read re-injected the file the child had just
  # edited: 604 of 1 281 file reads in the run behind the issue (47 %) were a second read of a path the session already
  # held, their results carrying 2 838 881 characters against 200 379 withheld. The bound is what the branch owes, and
  # the case drives it through the CLI — the same file the child's hook loads.
  '886.1@-@../pi-trim-result.mjs@repeat#aVerificationReadIsBoundedNotHandedOverWhole@the bound on the read that follows the session’s own edit, so the branch hands the whole file back and the child is injected again with what it just edited (issue #886)@s|if (earlier.sha !== sha) return verificationResult(text, read, earlier, tool, record);|if (earlier.sha !== sha) return text;|'

  # 97.x — the gate an item ran and the round that read its diff reach the item's record whichever arm it ended on
  # (issue #813). `gate_field` was computed 448 lines before the `falsified` arm and passed by the `closed` arm alone, so
  # a blocked item — the arm most gates end in — recorded `metrics.gate: ""` and `report.sh` ordered a re-run of a gate
  # whose tally was on disk (the item's own record: #798 ran its gate for 856 s and recorded an empty field); the round
  # before the gate was read for its blocking count and its verdict was dropped, so the same item said no round was
  # read beside that round's own spend. Both halves carry one case each.
  '97.1@-@tools/loop/run.sh@run#aRedGateIsBlockedByTheTail@the gate tally the four arms that do not close pass, so an item that ran the gate and then blocked records an empty field and is ordered a re-run it already paid for (issue #813)@s|^        --gate "\$gate_field" \\$|        --gate "" \\|'
  '97.2@-@tools/loop/run.sh@run#aBlockedItemRecordsTheRoundThatReadIt@the verdict and the count of the round that read the diff, so an item that read one records `off`/`0` beside the spend that round made (issue #813)@s|^  if \[ -z "\$pre_gate_refusal_verdict" \] \&& \[ -n "\$pre_gate_verdict" \]; then$|  if false; then|'
  # 98.x — what a close over a red gate records (issue #811). Measured 2026-11-06: 3 of the 7 closed items of one run
  # carry `errors=1` / `failures=1` beside `verdict: closed`, each waived in prose inside its closing child transcript,
  # so the same flake was diagnosed twice in one run and counted zero times. The refusal is what makes the clause a
  # field rather than a sentence, the write is what the report counts, and the run is what carries the child's clause
  # into the record; one case each.
  '98.1@-@tools/loop/state-item.sh@state#aCloseOverARedGateWithoutAWaiverIsRefused@the refusal of a close over a red tally that records no waiver, so the judgement lives in a transcript and the item reads `closed` with `errors=1` (issue #811)@s|^  elif \[ "\$result" = done \] && .*$|  elif false; then|'
  '98.2@-@tools/loop/state-item.sh@state#aCloseOverARedGateRecordsWhyItWasWaived@the clause a close over a red gate was waived with, so a report can count the waiver instead of trusting prose (issue #811)@s|^                           gateWaived:(if \$gw == "" then null else \$gw end),$|                           gateWaived:null,|'
  '98.3@-@tools/loop/run.sh@run#aCloseOverARedGateIsWaivedOrBlocked@the clause the closing child recorded, so the run blocks an item it was handed a waiver for and the record never says why the red was taken (issue #811)@s|^  gate_waived=\$(report_field "\$final_report" LOOP-GATE-WAIVED)$|  gate_waived=""|'
  # 99.x — the closure's claim read against the base branch (issue #715). Measured 2026-10-30: six branches carried
  # work the base did not have and five of them belonged to items the tracker showed `CLOSED status/fixed-by`, because
  # a closure's evidence is a branch and nothing compared it with the branch it has to be an ancestor of. Two halves,
  # one case each: the tooling's own refusal (`tools/issues/tests/close-mutations.json` A1.6) and the loop's ask, which happens
  # *before* the state write so a refused closure leaves the item unsettled.
  '99.1@-@tools/loop/lib.sh@labels#closeRefusesACommitTheBaseDoesNotCarry@the loop asking the base branch before it settles the item, so the state write lands and the closure is refused after it — the item reads settled on a fix the tree does not have, which no later run revisits (issue #715)@s|^  git -C "\$LOOP_ROOT" merge-base --is-ancestor "\$commit" "\$base" >/dev/null 2>&1 \&\& return 0$|  return 0|'
  # 261.1 — the profile's shaping list and the run's write are one answer (issue #738). The list named
  # `needs-diagnosis` while `run.sh`'s skipped arm escalated that verdict to the decision label and never wrote the
  # shaping one, so the declaration and the write disagreed and no case compared them: the matrix case called
  # `labels.sh` directly, which is not a path a run takes. Putting the verdict back in the list is what the new case
  # reads.
  '261.1@-@../tooling.json@run#aNeedsDiagnosisSkipCarriesTheLabelsTheProfileNames@the verdict the profile declares a shaping verdict while the run escalates it, so the list and the labels a skip leaves disagree (issue #738)@s%^    "shapingVerdicts": \["unspecifiable", "too-wide", "not-spec-shaped"\],$%    "shapingVerdicts": ["needs-diagnosis", "unspecifiable", "too-wide", "not-spec-shaped"],%'

  # 262.x — a gate record names the tree it measured (issue #819). Measured 2026-10-22: a change was archived with a
  # gate its own round-2 corrections never ran — every XML in that archive's `evidence/gate/` is stamped 12:23–12:26
  # against the round-2 runs at 12:42–12:43 — and nothing in the tree could say so. The record loses the identity
  # (262.1), the run stops writing the same identity beside the diff a round is handed (262.2), the digest stops
  # depending on the change at all (262.3), and the one derivation stops leaving out the generated trees the round's
  # diff leaves out (262.4), which is the state where the gate and the round name two trees on a tree nobody corrected.
  '262.1@-@tools/loop/gate.sh@gate#aThirdFullRunInOneSessionIsRefused@the tree a full run records, so its record cannot be attributed to the content it measured (issue #819)@s|^    printf '\''%s\\t%s\\t%s\\n'\'' "\$session_key" "\$gate_argv" "\${tree_identity:-head=unknown diff=unknown}" >> "\$runs_record" 2>/dev/null \|\| true$|    printf '\''%s\\t%s\\n'\'' "$session_key" "$gate_argv" >> "$runs_record" 2>/dev/null \|\| true|'
  '262.2@-@tools/loop/evidence.sh@run#aReviewDiffNamesTheTreeItWasWrittenFrom@the identity a round is handed beside its diff, so the reviewer compares a gate against a tree it never saw (issue #819)@s|^  loop_change_identity "\$worktree" "\${base:-\$1}" > "\$2\.identity"$|  true|'
  '262.3@-@tools/loop/lib.sh@gate#aThirdFullRunInOneSessionIsRefused@the digest of the change itself, so a tree corrected after the gate reads as the tree the gate measured (issue #819)@s|^  printf '\''head=%s diff=%s'\'' "\$head" "\$digest"$|  printf '\''head=%s diff=%s'\'' "$head" "0000000000000000"|'
  '262.4@-@tools/loop/lib.sh@gate#theGateAndTheRoundNameOneTree@the path set the one derivation leaves the generated trees out of, so a gate reads its own evidence as a correction of the tree it measured (issue #819)@s|^  loop_tree_identity "\${1:-}" "\${2:-}" "\$(loop_conf_value LOOP_REVIEW_EXCLUDE_PATHSPEC)"$|  loop_tree_identity "${1:-}" "${2:-}"|'
  # 262.5–262.7 are the change's *own* files and the order the run writes them in (issue #837): an open change is
  # gitignored, so it was in no listing the derivation read while its archived self was in one — the archive's move
  # and the run's tail both moved the digest of a change nobody corrected. The enumeration (262.5), the archive's date
  # prefix (262.6) and the restore a red gate owes (262.7) are the three halves three cases read.
  '262.5@-@tools/loop/lib.sh@gate#aMovedChangeNamesTheSameTree@the files a change carries in the digest, so a change being worked is in no listing the derivation reads while every path of its archived self is (issue #837)@s%^    git -C "\$tree" ls-files --others --ignored --exclude-standard \${ignored\[@\]+"\${ignored\[@\]}"} 2>/dev/null; } | sort -u |$%    true; } | sort -u |%'
  '262.6@-@tools/loop/lib.sh@gate#aMovedChangeNamesTheSameTree@the date prefix removed from a change path under the archive, so a change renamed into the archive is a different tree from the one the gate named (issue #837)@s%^      if \[ -n "\$prefix" \]; then$%      if [ -z "$prefix" ]; then%'
  '262.7@-@tools/loop/lib.sh@gate#aRedGateRestoresTheChangeToItsUnarchivedName@the move that puts a change back under its unarchived name, so an item whose gate did not pass is left archived and the next attempt reads it as work nobody graded (issue #837)@s%^  if ! mv "\$tree/\$archived" "\$tree/\$target" 2>/dev/null; then$%  if true; then%'
  # 848.x — a gate's tallies belong to the run that wrote them (issue #848). The tally directory is one path the
  # profile names, so a step file an earlier run left survived the next one and a reader copying the directory copied
  # a step the gate never ran (measured 2026-11-10, item #830). The sweep (848.1) is what leaves no earlier run's
  # carrier in it; the refusal (848.2) is what keeps two gates of one tree from writing it at once.
  '848.1@-@tools/loop/gate.sh@gate#aCarrierAnotherRunWroteIsNotReadAsThisOnes@the sweep that leaves no carrier an earlier run wrote in the tally directory (issue #848)@s|^  rm -f "\$tally_root"/\*\.xml 2>/dev/null \|\| true$|  : # the mutation leaves the carrier an earlier run wrote|'
  '848.2@-@tools/loop/gate.sh@gate#aSecondGateRefusesWhileOneRuns@the refusal of a second gate of one tree while another holds the tally directory (issue #848)@s|^    if \[ "\$holder_pid" -gt 0 \] && kill -0 "\$holder_pid" 2>/dev/null; then$|    if false; then|'
  # 849.x — the gate column is the tally the item's own gate wrote (issue #849). The first record restores the reading
  # the change replaced: every XML under any `test-results` path in the worktree, capped at 20, instead of the one
  # directory the item's gate writes — the case then fails on the number it reads for an item whose own gate wrote
  # nothing, because the tracked evidence an archived change carries answers the arm that asks whether this item's gate
  # ran. The second record restores the `0 xml` an ungated item carried instead of no gate result at all, which is what
  # kept `tools/loop/report.sh` from naming the item on its "re-run the gate for #N" line.
  '849.1@-@tools/loop/gate-arm.sh@run#theGateColumnNamesThisItemsGateResult@the gate evidence read from one directory, not from every test-results path in the tree (issue #849)@s|^    gate_xmls=$(find "$gate_tally_dir" -maxdepth 1|    gate_xmls=$(find "$worktree" -path "*test-results*" -name "*.xml" 2>/dev/null \| head -20)|;;s|^  if \[ -n "\$gate_tally_dir" \] && \[ -d "\$gate_tally_dir" \]; then$|  if true; then|'
  '849.2@-@tools/loop/gate-arm.sh@run#theGateColumnNamesThisItemsGateResult@the empty field an item that claimed no gate and left no tally carries, so the report names the gate a caller is owed (issue #849)@s|^  else$|  elif false; then|'
  # 100.1 — the record an unreadable item gets instead of the stop, and the `break` that follows it (issue #808).
  # Restoring the stop is what the base did: the item is left unrecorded and the run ends on one item's socket. The
  # `--note` line that followed the record is left as a second command and fails harmlessly (`|| true`), so the
  # mutated file stays valid. The `break` is restored with it, because a `stop_run` that only records leaves the
  # candidate in the queue and the run takes it again — the case would be killed by its own timeout instead of
  # failing at its first assertion, which is the shape `tools/loop/tests/loop-mutations.sh:1175–1182` names as unreadable.
  '100.1@-@tools/loop/worktree-arm.sh@run#anUnreadableItemIsNotTheEndOfTheRun@the record an item the tracker did not answer for gets and the break that follows it, so a read that fails is the whole stop again and the item is left unrecorded (issue #808)@s|^    loop_state done "\$issue" --result blocked --verdict unreadable \\$|    stop_run "gh could not read #\$issue — the tracker did not answer" \\|;;s|^    return 1$|    return 2|'
  # 101.1 — the reading that asks a phase whose answer is not an answer once more (issue #810). Without it the gate
  # child's 0-byte report starts no tail and the item is decided from the empty file, so its reason is the arm that
  # names the item's own tree: "reported success but no archived change appears in the run's diff" over a branch that
  # carries a commit, which is the note item #755 was recorded with after 11 m 49 s.
  '101.1@-@tools/loop/child.sh@run#aPhaseThatAnswersNothingIsThatPhasesFailure@the reading that asks a phase whose report carries no closing line once more, so a child that exits 0 and answers nothing is read as the item'"'"'s own tree (issue #810)@s|^  if \[ "\$gate_exit" -eq 0 \] && ! gate_answered "\$gate_report"; then$|  if false; then|'
  # 102.1 — the refusal read out of the child's own stream and named in the stop (issue #828). Without it the stop is
  # the shape the run always wrote — the status and the answer's size — which could not tell a provider that refused
  # every call from a child that broke, so a run ended on the first refused child and its record named neither the
  # provider nor the refusal. The engine is otherwise unchanged: only the value named in the reason is emptied.
  '102.1@-@tools/loop/run.sh@run#aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault@the refusal read from the child'"'"'s own event stream and named in the stop reason, so the empty answer a refused provider leaves reads once more as a broken child (issue #828)@s|^    refused_by=\$(child_refusal "\${events_file:-}")$|    refused_by=""|'
  # 263.x — which child owns a selection (issue #816). The change child was told "It runs none of them" and the round
  # before the gate refused the checks it had not run for want of a log, so item #798's child ran the gate's own
  # selection inside its own session — 129 cases in 219.93 s and 349 cases in 446.01 s — and the gate child then ran
  # both again. One record per prompt that states the split, each mutating the sentence its case asserts. Renumbered
  # from the branch's own 95.x when this landed: the tree had already spent 95.1 on the bounds issue #815 records.
  '263.1@-@tools/loop/prompts/worker-reference.md@prompt#theChangeChildCitesTheMeasureBlockAndRunsNoSuite@the gate named as the owner of the full selection, so the change child runs that check itself (issue #816; the paragraph is the reference file the prompt names since #1082)@s|gate owns the full selection|the gate is run by the child that runs it|'
  '263.2@-@tools/loop/prompts/pre-gate-review.md@prompt#thePreGateRoundRefusesOnlyWhatTheGateCannotSettle@the claim the round before the gate may refuse, so a check the gate will run is refused for want of a log the change child never produced (issue #816)@s|a claim the gate cannot settle|a claim nobody has logged|'
  # 264.x — the retry a transient failure earns (issue #752). A child that never started is not a verdict about the
  # item, and the run used to read it as one about the window: the pair of them ended a 360-minute run 125 s in. One
  # record for the retry itself, so the case fails without it; one for the cap, so a class that keeps failing is an
  # answer about the run and not a loop. The second mutates only the comparison, leaving the retry in place.
  '264.1@-@tools/loop/run.sh@run#aChildThatNeverStartedIsRetriedBeforeTheRunStops@the budgeted retry the never-started stop spends before it ends the run, so one refused provider costs the item its retry and not the window (issue #752)@s|^    if \[ "\$retry_spent_child_start" -lt "\$retry_max" \]; then$|    if false; then|'
  '264.2@-@tools/loop/run.sh@run#theRetryCapIsSpentAndTheRunStops@the cap that makes a class which keeps failing an answer about the run, so the retries stop instead of looping (issue #752)@s|\[ "\$retry_spent_child_start" -lt "\$retry_max" \]|[ "\$retry_spent_child_start" -le "\$retry_max" ]|'

  # 265.1 and 265.2 are issue #809's two invariants: the run's rate of items its own bound ended, and the files the
  # patch such an item kept carries. Each removes one half of the line and nothing else, so the case that fails is the
  # one that half belongs to — the count is still read and the item still named, and only the figure read out of it is
  # gone.
  '265.1@-@tools/loop/report.sh@report#theBoundRateIsNamed@the share the rate line prints, so the run'"'"'s own bound reads as the zero it did not measure (issue #809)@s|^  tenths=\$(( (hits \* 1000 + all / 2) / all ))$|  tenths=0|'
  '265.2@-@tools/loop/state-item.sh@state#aCutRecordsTheFilesItsPatchCarries@the count of files the kept patch carries, so what a bound ended is named and never priced (issue #809)@s%^                  leftoverFiles:.*tonumber.*$%                  leftoverFiles:null,%'
  # quota-hold.x — the quota a run waits on instead of ending on. The records for the change that added the hold
  # (2026-11-08), labelled by the change rather than by a tracker item: the wait is turned into a status of the
  # run (6), the check that could not be made stays no refusal, an empty key stays no question, the wait moves the
  # deadline with it, and the run pauses on the status instead of reading it as a stop.
  'quota-hold.1@-@tools/loop/state-queue.sh@state#aQuotaWindowIsAHoldNotAStop@the hold a reader returns becoming the run paused status, not one of its stops@s|^          exit "\$LOOP_HOLD"$|          exit "$LOOP_STOP"|'
  'quota-hold.2@-@tools/loop/state-queue.sh@state#aQuotaCheckThatCannotBeMadeIsNotARefusal@the reading that could not be made staying no refusal@s|^          loop_note "state: the quota check|          exit "$LOOP_HOLD" # the mutation holds on a reader that failed|'
  'quota-hold.3@-@tools/loop/state-queue.sh@state#noQuotaCommandAsksNothing@an empty key meaning no question at all@s|^    quota_cmd=\$(loop_conf_value LOOP_QUOTA_CMD)$|    quota_cmd="\${quota_cmd:-bash .pi/quota-stub.sh}"|'
  'quota-hold.4@-@tools/loop/state-run.sh@state#aHoldMovesTheDeadlineWithIt@the wait moving the deadline with it, so a pause is not spent budget@s|.run.deadlineEpoch += \$seconds|.run.deadlineEpoch += 0|'
  'quota-hold.5@-@tools/loop/run.sh@run#aQuotaHoldPausesTheRunAndResumesIt@the run pausing on a hold instead of ending on it@s|^  if \[ "\$next_status" -eq "\$LOOP_HOLD" \]; then$|  if false; then|'
  'quota-hold.6@-@tools/loop/report.sh@report#theSpendIsWorkNotWaiting@the spend figure excluding the wait, so a paused run reports work rather than clock@s|\$(date +%s) - run_epoch ) / 60 - paused_min|$(date +%s) - run_epoch ) / 60|'
  'quota-hold.7@-@tools/loop/run.sh@run#theQuotaSwitchIsExplicit@the flag emptying the reader key for one run, so a person can start a run whose provider the reader does not answer for@s|^  export LOOP_QUOTA_CMD=""$|  : # the mutation keeps the reader armed|'
  'quota-hold.8@-@tools/loop/loop.conf@run#theQuotaSwitchIsExplicit@a set-but-empty environment value winning over the file, so the key can be switched without editing it@s|{LOOP_QUOTA_CMD-bash|{LOOP_QUOTA_CMD:-bash|'
  # role-model.x — the model a role's tokens were charged to (issue #823). The model is read off the same `turn_end`
  # message the usage is, so a reader that drops it records the price of a decision and no subject; the row the
  # trend prints names it, so a row that omits it prints a model the report never checked; and a role no model
  # explained keeps a row of its own, so dropping that row loses tokens the line still counts.
  'role-model.1@-@tools/loop/core/Spend.java@report#aRolesTokensRecordTheModelThatAnswered@the model a turn answered with, so a role total names no model and every archived item is a price without its subject (issue #823)@s#turn.model = model instanceof String text && !text.isEmpty() ? text : null;#turn.model = null;#'
  'role-model.2@-@tools/loop/report.sh@report#aRolesTokensRecordTheModelThatAnswered@the model the trend names in a role row, so the line prints a row a reader cannot tell apart from the bare role total (issue #823)@s#if .model == null then#if true then#'
  'role-model.3@-@tools/loop/report.sh@report#aRoleWhoseTurnNamedNoModelKeepsItsRow@the row of a role no model explained, so the rows the line prints no longer add up to the total it is over (issue #823)@s#map(select(.tok > 0))#map(select(.tok > 0 and .model != null))#'
  # 832.1, 832.2 and 832.3 are issue #832's three invariants: the bucket a turn no `session` record reaches is counted
  # in, the turn the stream ends **inside** is a turn too (so the buckets are exactly the total), and the clock the
  # phase line is a share of. The first sends the orphan region back to the prompt the stream no longer carries, which
  # is the reading that counted those turns in the total and in no bucket; the second drops the pending usage the
  # `turn_end` never closed, which is the 200 800 tokens of item 819 the round-2 review measured; the third removes the
  # denominator, so the line prints the three buckets as if they were the clock.
  '832.1@-@tools/loop/core/Spend.java@report#aTurnNoSessionRecordReachesIsItsOwnBucket@the bucket the turns no session record reaches are counted in, so the spend is in the item total and in no bucket of the split (issue #832)@s#        if (orphan) {#        if (false) {#'
  '832.2@-@tools/loop/report.sh@report#thePhaseLineNamesTheClockItIsAShareOf@the share of the item clock the three phase buckets are, so the line prints their total as if it were the run (issue #832)@s#if \$phsWall != null and \$phsWall > 0 then#if false then#'
  '832.3@-@tools/loop/core/Spend.java@report#aTurnNoSessionRecordReachesIsItsOwnBucket@the turn the stream ends inside is a turn of its region, so the buckets the split holds are exactly the tokens the total holds (issue #832)@s#        if (current.pendingUsage != null) {#        if (false) {#'
  # 266.x — the patch a bound-ended child left is the next attempt's input (issue #754). The run commits nothing that
  # child did not claim, so the item's branch stood at the base and every later run paid for the same reading from zero:
  # 44 kept patches were never read, #791's 7728 lines among them. Three rules, one case each: the start finds the
  # patch and applies it before a worker exists (`266.1`), a patch that does not apply is recorded with the item
  # (`266.2`), and that record reaches the item's note through the one arm that writes it (`266.3`). The three patches
  # the owner measured — items/791 exit 1, items/729 exit 1, items/16 exit 128 — are what makes the second rule the
  # item rather than a footnote.
  '266.1@-@tools/loop/worktree.sh@run#aBoundEndedItemsKeptWorkIsResumedByTheNextStart@the start reading the patch a bound-ended child left, so the item is worked from zero and the kept work is read by nobody (issue #754)@s#^  \[ -s "\$patch" \] [|][|] return 1$#  return 1#'
  '266.2@-@tools/loop/worktree.sh@run#aKeptPatchThatDoesNotApplyIsRecordedAndTheItemStartsFromTheBase@the record of a patch that does not apply, so the item starts from the base and nothing says why it did (issue #754)@s#^  record_resume "\$item" "\$patch" no-apply$#  : #'
  '266.3@-@tools/loop/state-item.sh@run#aKeptPatchThatDoesNotApplyIsRecordedAndTheItemStartsFromTheBase@the reading that puts the resume the start found into the item note, so the record is written and no reader of the item finds it (issue #754)@s#^  \[ -z "\${resume_note:-}" \] [|][|] note=.*$#  :#'
  # 267.x — a rotation keeps the records the spend is computed from (issue #840). Keeping the newest half of the lines
  # dropped the oldest half, and the oldest half is where `turn_end` and `tool_execution_end` live: nine of fifteen
  # streams in the run of 2026-11-09T21:42:41Z rotated and dropped 1 697 `turn_end` records against 1 372 recorded
  # turns, so the item's spend was a lower bound printed as a measurement. Two rules, one case each: the delta pass
  # removes the deltas and nothing else (`267.1`), and the usage a turn falls back to survives their loss (`267.2`,
  # without which the delta pass would be a rotation that keeps every turn and records none of their tokens).
  '267.1@-@../pi-child-events.sh@adapter#aRotatedStreamKeepsEveryTurnEnd@the delta pass that drops the streamed deltas and keeps every record line, so a rotation is decided by line position again and takes the records the spend is summed from (issue #840)@s#^  delta_types=.*$#  delta_types='"'"'"type": *"no-line-of-this-kind"'"'"'#'
  '267.2@-@tools/loop/core/Spend.java@state#theSpendSurvivesTheLossOfItsDeltaLines@the usage a turn falls back to when a rotation has taken the update it ended on, so a rotated item records no tokens at all and its cost is a lower bound under a name that reads as a measurement (issue #840)@s#Object usage = current != null ? current : Json.path(event, "message", "usage");#Object usage = current;#'
  # 971.1 — the fallback summarises the turns it passes again instead of cutting them (issue #971). The mutation puts
  # the delete back: a prefix `turn_end` reaches no branch of the summary and goes with its payload, so a rotated
  # stream answers fewer turns than the item had and the figures read off it are a lower bound under a name that
  # reads as a measurement.
  '971.1@-@../pi-child-events.sh@run#aRotatedStreamKeepsEveryTurn@the summary record a fallback writes for each turn it passes again, so a rotated stream answers every turn the item had and no figure of it is a lower bound (issue #971)@s#^              elif \$e.type == "turn_end" then#              elif false then#'
  # 972.1 — the per-item table names the model the item worker ran in (issue #972). The mutation takes the column
  # back out: the row carries no model, so two items of one run are read as one budget and the row a reader compares
  # against another is priced without the model that spent it.
  '972.1@-@tools/loop/state-readers.sh@report#theItemTableNamesTheSessionModel@the model the item worker ran in named on its row, so two items of one run are compared by cost alone and a role that crossed models reads as one budget (issue #972)@s# \\($roundcol) | \\($modelcol) |") end),# \\($roundcol) |") end),#'
  # 972.2 — the same column read for a state that records no model. The mutation takes the column out, so the cell
  # the case reads is absent rather than `-`: a state written before the field existed would print nothing where the
  # report spells an unmeasured figure.
  '972.2@-@tools/loop/state-readers.sh@report#aStateWithNoModelPrintsADash@the dash a state with no recorded model prints, so a state written before the field existed carries an empty cell where the report spells a figure it did not measure (issue #972)@s# \\($roundcol) | \\($modelcol) |") end),# \\($roundcol) |") end),#'
  # 268.1 — a truncated spend says so (issue #841). The rotation #840 leaves on a stream whose records alone outgrow
  # the bound is recorded, and the report names the items whose figures are a lower bound with the figure each
  # dropped: a line that counts them and names none tells a reader a figure is short and not which, which is the
  # defect one line further out.
  '268.1@-@tools/loop/report.sh@report#aTruncatedStreamSaysSo@the items the truncated line names, so a reader is told a figure is a lower bound and not which item it is short for (issue #841)@s%^           + ".*join(.*))"$%           + ""%'
  # 269.1 — the rework round's turn bound is a measured 150, and the run's header prints it (issue #842). The role is the
  # sixth turn-bound key and the header listed five, so a run could be ended at a bound its own header never named.
  # `269.1` restores the p95 the value was measured away from, and what it proves is the **value**: the header prints
  # whatever the key holds, so a header that names 100 and a run that applies 100 agree — the case reddens because it
  # quotes the six figures, not because the two disagree. `269.2` is the omission itself: the rework round dropped from
  # the header loop, where the run applies 150 and the header prints five roles.
  '269.1@-@tools/loop/loop.conf@run#eachChildIsBoundedByItsOwnRolesTurns@the figure the rework round key recorded, so the role keeps the p95 100 the measured experiment replaced and the case that quotes the six header figures reddens (issue #842)@s|^LOOP_CHILD_TURNS_MAX_WORKER_REWORK=150$|LOOP_CHILD_TURNS_MAX_WORKER_REWORK=100|'
  '269.2@-@tools/loop/run.sh@run#eachChildIsBoundedByItsOwnRolesTurns@the rework round in the header loop, so the header names five roles while six keys bound a child and the one bound this change moves is the one the run cannot be audited for (issue #842)@/^child_turn_bounds=""$/,/^for role in /s#^for role in worker worker-gate worker-tail worker-rework reviewer reviewer-pre-gate; do$#for role in worker worker-gate worker-tail reviewer reviewer-pre-gate; do#'
  # 270.x — a reading phase's context bound is its own (measured 2026-11-10). The item's one number sat inside the
  # population that finishes: over the day's three runs 19 items were attempted, 9 recorded `cut`, and 8 of them ended at
  # a largest context of 199 178–211 475 against the recorded 200 000 while the six that closed read 114 522–192 886.
  # Every one belonged to a role whose work is reading the item — the rework worker and the review round. Three rules,
  # one case each: the role's key is read first (`270.1`), the key the transcript names is the one that fired (`270.2`),
  # and the header prints every role's figure (`270.3`).
  '270.1@-@tools/loop/child.sh@run#eachRoleIsBoundedByItsOwnContext@the role key read before the item key, so a review round is ended by the item number however much of the item its work may read (measured 2026-11-10: 8 of 9 cuts)@s|--prefix LOOP_ITEM_CONTEXT_MAX|--prefix LOOP_ITEM_CONTEXT_UNREAD|'
  '270.2@-@tools/loop/child.sh@run#eachRoleIsBoundedByItsOwnContext@the key the transcript names, so a child ended by its role reading bound is recorded as having reached the item bound — the field a person reads to know which bound fired (measured 2026-11-10)@s|^  if \[ "$ctx_bound" != "$item_context_max" \]; then ctx_bound_key=$(child_context_bound_key "$role"); fi$|  : # the mutation names the item key for every role|'
  '270.3@-@tools/loop/run.sh@run#eachRoleIsBoundedByItsOwnContext@the per-role figures the header prints, so a bound a run enforces on six roles is a bound it names nowhere and cannot be audited for (issue #842, the same rule the turn bounds follow)@s|^  child_context_bounds="${child_context_bounds:+$child_context_bounds,}$role:$(child_context_bound "$role")"$|  child_context_bounds=""|'
  # …and the rate the cuts are judged by counts them (`270.4`): `cut` exists for exactly one reason, while the
  # mechanism field is kept off a round a review bound ended, so a run whose cuts were all review rounds printed
  # `0 of N` with its items being thrown away (2026-11-10).
  '270.4@-@tools/loop/report.sh@report#theBoundRateIsNamed@the half of the hit that reads the result, so every item a review bound ended is counted as no hit and a run at five times the archive rate reads like a healthy one (measured 2026-11-10)@s|^bound_hit_result=.*$|bound_hit_result=false|'
  # 923.x — which bound ended an item, and which ended a round it ended, are figures the archive can be totalled by
  # (issue #923). `bound` says the run ended the item and not what it spent, so six items a bound ended had no key
  # and no figure between them; the two records below are the two arms that carry them — the item's own
  # (`boundKey`/`boundValue`) and the round's (`metrics.roundBound`), which never becomes the item's class.
  '923.1@-@tools/loop/run.sh@run#aBoundEndedItemRecordsItsBound@the key a bound-ended item is cut at, read from the child’s own LOOP-TIMEOUT line, so the item records the class `bound` and no figure for what it spent and the archive can be totalled by the class alone (issue #923)@s|^\( *\)bound_key=.*$|\1bound_key=""|'
  '923.2@-@tools/loop/review-arm.sh@run#aRoundTheRunEndedRecordsItsBound@the round’s own ending, so a review round the run ended at its bound is `cut-short` with no record of the round, the key or the figure — the state `#898` and `#883` were filed with (issue #923)@s|^\( *\)round_bound_key=.*$|\1round_bound_key=""|'
  # …and the archive is totalled by the same derivation (issue #922): 119 of its 179 blocked records name no
  # mechanism, and a reader that takes the field alone counts that absence as a class of its own — the analysis
  # pass printed it as `unclassified 119`, where 21 of the 119 are `bound` and the rest are undecidable.
  '922.1@-@tools/loop/report.sh@report#theArchivesClassesAreDerivedNotInvented@the archive’s tally counting an absent class as a class, so the dash the archive prints reads as a measured `unclassified` and the record the derivation decides is counted on neither side (issue #922)@s|{cls: (stop_class),|{cls: (.stopReason // "unclassified"),|'
  # 898.x — a bound that ended a review round is the item's class, not only the round's (the run's items #898 and #883). Both runs
  # read `cut` with an empty `stop` cell: #898 was ended by the reviewer's turn bound at 110 turns and #883 by the
  # item's context bound inside the reviewer phase, so a reader needed the child's transcript to tell a bound that
  # ended the item from an arm that recorded nothing. The class is written where the round is ended, before and after
  # the gate (`898.1`, `898.2`), and the key the item carries is the round's own (`898.3`), read from the round's
  # `LOOP-TIMEOUT` line by the same reader the item's own child's class uses.
  '898.1@-@tools/loop/review-arm.sh@run#aReviewRoundBoundIsTheItemsStopClass@the class the bound leaves on an item whose review round it ended, so the state is `cut` with `stopReason: null` however many rounds the bound threw away — the record #898 and #883 were filed with — while the round’s own field still names it (item #898 of the run)@/^    if \[ -n "\$reviewer_timeout_line" \]; then$/,/^    fi$/s|^      stop_reason="bound"$|        stop_reason=""|'
  '898.2@-@tools/loop/run.sh@run#aPreGateReviewEndedAtItsBoundNamesIt@the class the bound leaves on an item whose round before the gate it ended, so the round is named in the reason and recorded `blocked` then flipped to `cut` with no class at all (item #898 of the run)@s|; stop_reason="bound"$||'
  '898.3@-@tools/loop/run.sh@run#aReviewRoundBoundIsTheItemsStopClass@the key the item carries beside that class, read from the round’s own `LOOP-TIMEOUT` line, so an item a review bound ended names the bound but not the figure it spent and the archive cannot be totalled by it (item #898 of the run)@s|^  if \[ "\$outcome" = cut \]|  if false && [ "$outcome" = cut ]|'
  # 272.x — the gate is the call that runs it, not every call that names it (issue #830). The report splits an item
  # at its first gate turn, and the engine read every word of a command as a possible program: the five items the
  # item was filed from split at `gate.sh --plan` — the call Phase D asks for first, before it runs anything — and
  # at `sed`/`grep`/`git show` over the gate's own file, measured 2026-11-10 over the run's own record
  # `.pi/issue-loop/items/{719,738,808,810,819}/events.jsonl` (gitignored, so it is the run's evidence and not a
  # pointer a reader of the tree can follow; the archived `split-point.jq` and its log carry the numbers); so the
  # 67 % that read as spend after the gate was the item's own derivation. Three rules, one case: a plan asks and runs
  # nothing (`272.1`), the program may sit behind the `cd …` prefix a child writes (`272.2`), and a command whose
  # argument is the gate's path only reads it (`272.3`). Renumbered from the branch's own 267.x when this landed: the
  # tree had already spent 267.1 and 267.2 on the stream rotation `fix-rotation-keeps-the-records` records.
  # The three definitions below moved from `state.sh` to `lib.sh` when issue #882 shared them with the run's own live
  # count of those calls, so the records that quote them name `lib.sh`: a record left at the old path mutates nothing
  # and reports itself stale.
  '272.1@-@tools/loop/lib.sh@report#aCallThatNamesTheGateIsNotAGateRun@the exclusion of a plan call, so the call that asks what a delta owes reads as the gate that decided the item and everything after it is spent after the gate (issue #830)@s#select(. == "--plan")#select(. == "--plan-never")#'
  '272.2@-@tools/loop/lib.sh@report#aCallThatNamesTheGateIsNotAGateRun@the cd prefix the program sits behind, so the gate a child runs from another directory reads as no gate at all and the item has no split (issue #830)@s#(if .\[0\] == "cd" then .\[2:\] else . end)#(if .[0] == "cd-never" then .[2:] else . end)#'
  '272.3@-@tools/loop/lib.sh@report#aCallThatNamesTheGateIsNotAGateRun@the word the command starts as the program, so a command that only names the gate path reads as a gate run and the item is split before its work (issue #830)@s#(($w | run_word) as \$prog#(($w | .[-1]) as $prog#'
  # 855.x — a check the gate would run is the gate time, whoever started it (issue #857). Measured on item #849 stream:
  # one `gate.sh` at 823 s and four check calls a child ran by hand for 674 s, all four standing before that gate call,
  # so a bucket that took only the `gate.sh` call held its 823 s and those 674 s were ordinary tool time, and the part
  # no gate run paid was in no field at all. One record per invariant the case pins: the map read as the programs
  # the gate's checks start, the count of the checks a child ran by hand, and the clause that prices them.
  '855.1@-@tools/loop/lib.sh@report#aCheckTheGateWouldRunIsTheGateTime@the profile map read as the programs the gate-s own checks start, so a suite a child runs by hand is ordinary tool time again and the gate bucket holds only the gate (issue #857)@s#^      def is_check: (($checks | length) > 0)$#      def is_check: (($checks | length) < 0)#'
  '855.2@-@tools/loop/report.sh@report#aCheckTheGateWouldRunIsTheGateTime@the clause that prices the part of the gate no gate run paid, so that part is in the bucket and named nowhere (issue #857)@s#if \$repMs > 0#if $repMs > 999999999#'
  '855.3@-@tools/loop/core/Spend.java@report#aCheckTheGateWouldRunIsTheGateTime@the count of the checks a child ran by hand, so the part of the bucket no gate run paid is priced at zero and an item that did pay the gate work itself records none (issue #857)@s#if (checkIds.contains(id) && !gateIds.contains(id)) {#if (false) {#'
  # 273.1 — a change child that answers nothing is that phase's failure, not the item's tree (issue #827). The reading
  # is taken once, before the phase that would run the gate, so the gate child and the tail are not started on a report
  # that says nothing and the outcome cannot fall through to the arm that names the item's diff. Mutation `273.1` drops
  # the reading: the change child's silence is then no fact at all, the gate phase is skipped on it, and the item is
  # blocked on "no archived change appears in the run's diff" — the reason #85 was recorded with.
  '273.1@-@tools/loop/run.sh@run#anEmptyAnswerOverACommitIsTheChangePhasesFailure@the reading of the answer a change child wrote, so a 0-byte report over a branch is an answer the phases after it were never asked for and the item is blocked on its own diff (issue #827)@s|^  if \[ "\$worker_exit" -eq 0 \] && \[ "\$worker_write_decides" -eq 0 \] && ! change_answered "\$gate_report"; then$|  if false; then|'
  # 970.1 — a change child that exited 0 and wrote no line the run reads is asked once more, from the checkpoint prompt,
  # before the item is blocked (issue #970). The retry arm is the one place that second asking is composed, and dropping
  # it leaves #827's arm to end the item on the first silence: `run#aPhaseThatWroteNothingIsAskedOnceMore` then reads a
  # blocked item whose retry never happened, which is the #892 shape (2 166 s and 6.29 Mtok for a 0-byte report).
  '970.1@-@tools/loop/child.sh@run#aPhaseThatWroteNothingIsAskedOnceMore@the relaunch of a change child that exited 0 with no line the run reads, so the first silence is the item outcome again and the work the phase did is lost (issue #970)@s|^  if \[ "\$worker_exit" -eq 0 \] && \[ "\$worker_write_decides" -eq 0 \] && \[ "\$retry_max" -gt 0 \] && \[ "\$retry_spent_child_start" -lt "\$retry_max" \] && \[ -n "\$worker_tree_work" \] && ! change_answered "\$worker_report"; then$|  if false; then|'
  # 274.1 — an item whose owner answered its branch question is work, not the same question asked again (issue #847).
  # The record removes the two things that arm does — read the answer and set the attempt's branch aside — so the
  # pre-screen meets the refused branch again, records the decision, and the run writes `agent/needs-decision` and
  # `status/on-hold` back over the answer `answer.sh` just removed: the state #830 sat in from 05:40:15Z to the end
  # of that day, and the four items of the 2026-11-10 run's 25 exclusions that shared its reason.
  '274.1@-@tools/loop/prescreen.sh@prescreen#anAnsweredBranchIsWorkNotADecision@the answer read and its attempt set aside, so an answered item is re-escalated with the label and the hold the answer removed and no answer can ever reach the run (issue #847)@s|^            if \[ "\$write" -eq 1 \] && \[ "\$attempt_state" != "adoptable" \]; then$|          if false; then|'
  # 275.x — an item the run's own bound ended is named once (issue #850). The action list took `resume` from the result
  # `cut` and `recover` from the presence of a kept patch, and a cut child that left work satisfies both, so #847 and
  # #839 of the run of 2026-11-11T11:37:08Z were 2 of that run's 12 actions twice — the second line saying the run's
  # clock ended them with 7 h 51 m of its budget left. Two rules, one case each: the recovery arm's guard is the
  # record's result and not its patch (`275.1`), and the patch a cut child left is named on the resume line that
  # already names the item (`275.2`).
  '275.1@-@tools/loop/report.sh@report#aCutItemIsNamedOnceAndItsKeptWorkWithIt@the guard that keeps a bound cut off the recovery line, so one item is listed twice and the second line names a clock that did not end it (issue #850)@s#select(.result != "cut") | select((.leftover // "") != "")#select((.leftover // "") != "")#'
  '275.2@-@tools/loop/report.sh@report#aCutItemIsNamedOnceAndItsKeptWorkWithIt@the path of the work a bound-ended child left, carried on the resume line, so the one line that names the item leaves the caller without the patch it kept (issue #850)@s#(.note // ""), (.leftover // "")#(.note // ""), ""#'
  # 276.x — a child the context bound ended is continued by the run that cut it (issue #851). The run of
  # 2026-11-11T11:37:08Z cut #847 at 200 174 tokens and #839 at 200 869, kept 1 010 460 B and 1 323 610 B in their own
  # patches — 44 % of its spend, closing nothing — stopped 435 min before its deadline with both in hand, and the next
  # run applied neither (2 of 2, `outcome: no-apply`). Two rules, one case each: the continuation itself (`276.1`), and
  # the reading it needs — a child's own lines rather than the whole stream it shares (`276.2`), without which the
  # continuation is ended on its first reading by the number that ended the child before it.
  '276.1@-@tools/loop/run.sh@run#aContextCutWorkerIsContinuedByItsOwnRun@the block that continues an item its own context bound cut, so the work is handed to the next run as a patch whose base has moved (issue #851)@s|^  while \[ "\$worker_exit" -eq "\$LOOP_CHILD_TIMEOUT" \] && child_ended_by_context_bound "\$worker_report"; do$|  while false; do|'
  '276.2@-@tools/loop/child.sh@run#aContextCutWorkerIsContinuedByItsOwnRun@the baseline that makes the context bound the child'"'"'s own reading, so a fresh session inherits the number that ended the child before it and the continuation is cut on its first reading (issue #851)@s|^  if \[ -f "\${LOOP_CHILD_EVENTS:-}" \]; then ctx_lines=.*$|  ctx_lines=0|'
  # 277.x — an action names the item path the tree holds (issue #855). `report.sh` built every item path from the
  # directory the state file sits in, and that directory is the loop root only while the state is the one in place:
  # `state.sh init` keeps the state it replaces under `runs/`, so the report of any finished run printed
  # `<loop>/runs/items/<n>` — measured on the run of 2026-11-11T11:37:08Z, whose `resume #847` and `resume #839` lines
  # named a directory the tree does not hold while `.pi/issue-loop/items/847/` had the item's 34 files. Two rules, one
  # case each: the item root is the loop root's `items` (`277.1`), and the sentence the item's own note already carries
  # is printed once (`277.2`).
  '277.1@-@tools/loop/report.sh@report#anActionNamesAnItemPathThatExists@the derivation of the item root from the loop root the state belongs to, so a report printed from an archived state names `.pi/issue-loop/runs/items/<n>`, a directory the tree does not hold (issue #855)@s#^\[ -d "\$item_root" \] || item_root=.*$##'
  '277.2@-@tools/loop/report.sh@report#anActionNamesAnItemPathThatExists@the guard that keeps the sentence the record already carries about the kept patch off the resume line, so the line prints it twice and a caller reads one path as two (issue #855)@s|^  if \[ -n "\$patch" \] && \[ "\${note#\*"\$patch"}" = "\$note" \]; then$|  if [ -n "$patch" ]; then|'
  # 278.x — the checkpoint the profile records is taken, not only printed (issue #856). The item's run of
  # 2026-11-11T11:37:08Z cut #847 at 200 174 tokens after 142 turns and #839 at 200 869 after 125 — 33 275 315 of its
  # 75 442 305 tokens (44.1 %) — and both had crossed the recorded 143 124 long before the stop. Three rules, one
  # case each: the split exists (`278.1`), it is recorded as the checkpoint's continuation rather than the stop's
  # (`278.2`), and it is taken only from a child that has work to continue (`278.3`), so the checkpoint does not become
  # the bound #836 refused to lower.
  '278.1@-@tools/loop/child.sh@run#aWorkerAtItsCheckpointIsContinuedBeforeTheBound@the checkpoint split itself, so the item keeps paying for the grown context until the stop cuts it and the work is handed to the next run (issue #856)@s|^      if \[ "\$item_context_warn" -gt 0 \] && \[ "\$ctx_max" -ge "\$item_context_warn" \] &&$|      if false &&|'
  # The line this record mutates moved with the continuation arm into `child.sh` when the row's body was lifted out of the entry (issue #1227): the file and the pattern's own indentation follow it, and the case it names is the one the split's step is read by.
  '278.2@-@tools/loop/child.sh@run#aWorkerAtItsCheckpointIsContinuedBeforeTheBound@the step the checkpoint split records, so a checkpoint continuation is written as the worker-continuation of the stop and a reader cannot tell which reading ended the phase (issue #856)@s|^    \*"the recorded context checkpoint of"\*) continuation_step=worker-checkpoint|    *"the recorded context checkpoint of"*) continuation_step=worker-continuation|'
  '278.3@-@tools/loop/child.sh@run#aWorkerAtTheCheckpointWithNoWorkRunsOn@the work the tree must carry before the checkpoint ends the child, so a session that has only read is cut at 90 000 and the item loses the stop the profile records (issue #856)@s|^        if \[ "\$ctx_has_work" -eq 1 \]; then$|        if true; then|'
  # 854.x — a skip's reason is the line the report prints (issue #854). The skip arm passed the child's sentence as
  # `--root-cause` and the constant `skipped by the worker` as `--note`, and `report.sh` prints the note, so the run
  # of 2026-11-11T11:37:08Z printed `#838 too-wide (skipped by the worker)` and `#844 stale (skipped by the worker)`
  # over two children that had written a paragraph each. One rule, one case: the note carries the reason the child
  # gave, and the constant is only the fallback for a child that gave none.
  '854.1@-@tools/loop/run.sh@run#aSkipPrintsTheReasonTheChildGave@the note the skip arm records, so the report prints the constant for every skip while the same record carries the child sentence (issue #854)@s|--note "\${root_cause:-skipped by the worker}"|--note "skipped by the worker"|'
  # 853.x — which tree fails the case a red gate names (issue #853). The field is what makes a block readable, so each
  # of its three halves is pinned by the case that reads it: the run's one attribution (`853.1`), the state's write
  # beside the waiver fields (`853.2`), and the log `tools/loop/gate.sh` writes for it (`853.3`). Each mutation empties
  # exactly one of them, so the case that fails is the one that half belongs to.
  '853.1@-@tools/loop/gate-arm.sh@run#aRedGateIsAttributedToTheTreeThatFailsIt@the attribution a red tally is recorded with, so every red gate reads as one verdict and the case the delta wrote is asked of the base tree (issue #853)@s|^    gate_attribution=\$(attribute_red_gate "\$gate_field" "\$gate_tally_dir" "\$worktree" "\$base")$|  gate_attribution=""|'
  '853.2@-@tools/loop/state-item.sh@run#aRedGateIsAttributedToTheTreeThatFailsIt@the field the record carries beside the tally and beside the waiver, so no run names which tree failed the case its gate named (issue #853)@s|^                           gateAttribution:(if \$ga == "" then null else \$ga end),$|                           gateAttribution:null,|'
  '853.3@-@tools/loop/gate.sh@gate#aRedGateWritesTheLogItIsAttributedFrom@the log written beside the tallies, so the one source a red gate is attributed from does not exist and every red reads `unattributable` (issue #853)@s|^  gate_log="\$tally_root/gate.log"$|  gate_log=""|'
  # 863.1 — an item a merge refused is an action of its own (issue #863). The record carries `stopReason:
  # unmergeable` and its refusal, and the report printed the item's decision line and no branch, no count and no
  # command, so the caller was handed a question where the run had recorded a repair. One arm, one case: the arm
  # reads the items a merge refused and nothing else does.
  '863.1@-@tools/loop/report.sh@report#anUnmergeableItemNamesItsLanding@the arm that reads an item a merge refused, so the refused landing is back behind a decision line and neither its branch nor the command that lands it is named (issue #863)@s|select((.stopReason // "") == "unmergeable")|select(false)|'
  # 864.1 — the round before the gate is a role of its own in the recorded split (issue #864). The state keyed a
  # session by the prompt file it was handed and the role map matched the word `reviewer` alone, so
  # `reviewer-pre-gate-prompt.md` was charged to `reviewer`: item #859 of the run of 2026-11-11T20:36:10Z recorded
  # `reviewer: 5576103` of the run's 9 840 445 tokens (56.7 %) with two reviewers inside the one figure, while
  # `tools/loop-spend.py` already read the two apart. One arm, one case: the pre-gate arm of the role map, without
  # which the phase that spent the money is back on the reviewer's account.
  '864.1@-@tools/loop/core/Spend.java@report#thePreGateRoundIsChargedToItsOwnRole@the arm that charges the round before the gate to its own bucket, so the reviewer figure holds two reviewers again and the item cannot say which phase spent its review tokens (issue #864)@s#            if (p.contains("pre-gate")) {#            if (p.contains("nothing-at-all")) {#'
  # 865.1 — a block names the class of the arm that stopped it (issue #865). `stopReason` was an optional field three
  # arms wrote and fifteen left null, so it was null on 108 of the archive's 127 blocked items and the report's `stop`
  # column printed `-` for 85 % of them. Every arm now writes its class through one helper, and this record empties
  # the field at that one place: the arm that reads the class out is the whole invariant, so the case's assertion on
  # the recorded class is the one that has to fail.
  '865.1@-@tools/loop/evidence.sh@run#anEmptyTreeIsRefusedBeforeTheGateChild@the class written beside a block by the arm that stopped it, so a blocked item reaches the record with a null mechanism and the report table prints `-` in its stop column for it (issue #865)@s|^  stop_reason="\$1"$|  stop_reason=""|'
  # 882.x — the checks a child runs by hand are the gate's own work, and nothing bounded them (issue #882).
  # `LOOP_GATE_RUNS_MAX` refuses a second full run through `tools/loop/gate.sh`, while the same work started outside it
  # was priced only after the child had ended, as `metrics.gateRepeat` (issue #857) — 226 such calls held 1.3 h of the
  # 3.1 h gate bucket of the run started 2026-11-13T05:47:11Z. Two rules, one case: the arm that ends a child past the
  # recorded number (`882.1`), and the clause that counts the program a call **runs** rather than every word of it
  # (`882.2`) — a call that only names the gate's own file is read and starts nothing.
  '882.1@-@tools/loop/child.sh@run#childPastItsCheckBoundIsCut@the arm that ends a child past the recorded check bound, so the checks a child starts by hand are counted in the report and never acted on, and the gate-s work is paid outside the gate (issue #882)@s|^      if \[ "\$checks_seen" -ge "\$checks_max" \]; then$|      if false; then|'
  '882.2@-@tools/loop/lib.sh@run#childPastItsCheckBoundIsCut@the clause that reads the program a call runs, so a call that only names the path of a program the gate-s checks start is counted as one that ran it and the transcript names four checks where the child ran two (issue #882)@s#select(($prog == $c) or ($prog | endswith("/" + $c)))#select(true)#'
  # 937.x — a programme the gate's map names, run whole, is the gate's work and not one of the child's checks (issue
  # #937). The run started 2026-11-18T22:18:25Z ended 4 of its 11 items at `LOOP_CHILD_CHECKS_MAX=40` while the
  # children ran 253 checks themselves, 1.9 h of the run's 9.6 h of item wall, and the item gate after each of the
  # four passed on the tree the bound had left: the 40 bought the gate's dearest work at a focused case's price. Two
  # rules, one case each: the arm that classes a whole run as the gate's (`937.1`), and the narrowing that keeps a
  # focused case a check (`937.2`) — a tree that dropped the second would bound no child at all.
  '937.1@-@tools/loop/lib.sh@run#aChildCheckSkipsTheGatesOwnSuite@the arm that classes a whole run of a check programme as the gate-s work, so the suite a child runs by hand is one of its 40 checks again and the bound cuts a child for the work the gate re-runs (issue #937)@s#or is_whole_check#or false#'
  '937.2@-@tools/loop/lib.sh@run#aFocusedCaseIsStillAChildCheck@the narrowing that keeps a call with --case or --tests a child-s check, so every call to a check programme reads as the gate-s and no focused iteration is bounded at all (issue #937)@s#select($w | whole)#select(true)#'
  # 882.x — the two defects the run of 2026-11-14 left behind. The gate's base was the remote's memory of the base
  # branch, and a tree that only lands never fetches: `origin/main` stood 7 commits behind local `main`, every gate
  # measured `HEAD..<stale sha>` and the self-test leg selected all 427 of its cases — 841 s a gate, 56 % of the item's
  # wall clock (`888.1`). And an answer of 0 bytes was evidence of nothing once the tree was not at the base, so a
  # continuation child that wrote an empty report exited 0, the retry budget was never spent and the item was recorded
  # blocked (`889.1`). The first record removes the branch's tip beating the run's record, the second the retry the
  # empty answer earns.
  '888.1@-@tools/loop/gate.sh@gate#theBaseIsReadFromTheRunNotFromTheRemote@the base branch tip read before the run record, so the base is a commit that cannot move and the gate measures the landings the branch already carries (issue #888)@s|^  if gate_base_ok "$recorded_base" && gate_base_ok "$branch_base" &&$|  if false \&\& gate_base_ok "$branch_base" \&\&|'
  '889.1@-@tools/loop/run.sh@run#anEmptyAnswerOverWorkIsRetriedBeforeTheStop@the guard that asks the 0-byte answer wherever the tree stands, so an empty report over a tree the item already moved is evidence of nothing again and the item is blocked with the budget unspent (issue #889)@s|\&\& \[ "$head_now" != "$base" \]; then|\&\& [ "$head_now" = "$base" ]; then|'
  # 861.x — a red case that flaked once is not the delta's (issue #861). The attribution #853 landed decides a red
  # tally from one base run, so a case that flaked once and a case the delta broke record the same answer and both
  # block: #849 blocked for 2 714 s on `worktree#keepsSourcesNotBuildOutput`, a red that reproduced at neither head.
  # The probe re-runs the one case the tally named in the item's own worktree (`861.1`), the refusal it stands in
  # front of (`861.2`), and the state backstop a caller that is not `run.sh` meets (`861.3`) — three halves of one rule.
  '861.1@-@tools/loop/evidence.sh@run#aFlakedCaseIsOffTheBlockedPath@the second look a red case is attributed by, so a case that fails again in the item own worktree is recorded as a flake and the item closes over the delta own red (issue #861)@s|^  ( cd "\$root" && timeout "\$bound" bash -c "\$rerun" ) >/dev/null 2>&1$|  : "\$root" "\$rerun" "\$bound"|'
  '861.2@-@tools/loop/gate-arm.sh@run#aFlakedCaseIsOffTheBlockedPath@the exception a flaked answer stands in the waiver place with, so the close over a red tally the second look did not reproduce is refused again and the item blocks (issue #861)@s|^    && \[ "\$gate_attribution" != "flaked" \]; then$|    && true; then|'
  '861.3@-@tools/loop/state-item.sh@run#aFlakedCaseIsOffTheBlockedPath@the same exception in the state backstop, so a caller that is not run.sh reads two rules for one close and refuses the record the run just made (issue #861)@s|^  elif \[ "\$result" = done \] && \[ "\$(gate_tally_state "\$gate")" = red \] && \[ "\$gate_attribution" != flaked \]; then$|  elif [ "$result" = done ] && [ "$(gate_tally_state "$gate")" = red ]; then|'
  # 918.x — a round the run%ss bound ended is restarted in this run, in a fresh session on the input the cap already
  # bounded and with what the cut round had written (issue #918). One record per half: the guard that decides whether a
  # restart is started at all (`918.1`, and it is the same guard before the gate and after it), the findings the
  # restart is handed (`918.2`), and the line the item%ss record keeps of the round (`918.3`). A fourth half — the
  # restart%ss own report name — is asserted by the case and left out of the set: with the name reverted to the cut
  # report%ss, the round still answers and every assertion the case makes still holds, so a record there would be one
  # the case cannot notice, which this harness reports as a failure of the harness rather than a pass.
  '918.1@-@tools/loop/review-arm.sh@run#aBoundCutRoundIsRestartedWithItsFindings@the guard that decides whether a round the bound ended is restarted, so the item is handed to the next run again and the reading the bound ended stays the item%ss question (issue #918)@s|&& review_restart_before_deadline; then$|\&\& false; then|'
  '918.2@-@tools/loop/evidence.sh@run#aBoundCutRoundIsRestartedWithItsFindings@the findings the cut round wrote, so the restarted round is handed the bound and none of what the ended reading had already decided (issue #918)@s|^  findings=.*$|  findings=""|'
  '918.3@-@tools/loop/evidence.sh@run#aBoundCutRoundIsRestartedWithItsFindings@the line the item keeps of a restart, so a round that answered after one reads in the record exactly as a round that answered first time (issue #918)@s|^    review_restart_line="\$line"$|    review_restart_line=""|'
  # 987.x — a round the run cut **twice** keeps both readings, so a person who resumes the item starts from what two
  # rounds found instead of from nothing (issue #987). Three halves, one per layer: the predicate that reads the
  # restart off the report own name (`987.3`), the file both readings are written into (`987.2`), and the note that
  # puts that file on the report resume line, the one line a caller gets about a cut item (`987.1`). The call sites
  # in `run.sh` are four and the case drives one of them, so a record there would be one the case cannot notice.
  '987.1@-@tools/loop/run.sh@run#aRoundCutTwiceKeepsBothReadingsFindings@the note that names the findings file to the caller, so the item state and the report resume line carry no account of the two readings the run paid for (issue #987)@s|if \[ -n "\$review_findings_file" \]; then|if false; then|'
  '987.2@-@tools/loop/evidence.sh@run#aRoundCutTwiceKeepsBothReadingsFindings@the write of the two readings, so the run spends a second session on the round and keeps neither reading anywhere (issue #987)@s#} > "$dest" 2>/dev/null || return 0#} > /dev/null || return 0#'
  '987.3@-@tools/loop/evidence.sh@run#aRoundCutTwiceKeepsBothReadingsFindings@the predicate that reads a restart off the report own name, so the second bound is recorded as the item cut and the two readings behind it are dropped (issue #987)@s#^  case "\$report" in$#  return 0; case "$report" in#'
  # 1045.x — the reading a restart **replaced** is the caller's to hand in, because the restart's own name cannot carry
  # which attempt was restarted: `run.sh` names it `<round>-restart.md` whichever attempt it cut, and a round whose
  # answer was cut on its way to the file is asked again before it is ever restarted (issue #1045). Two halves, one
  # per shape of the bug: a predicate that guesses the replaced reading off the final report's name, and a retry that
  # does not record the reading it replaced.
  '1045.1@-@tools/loop/evidence.sh@run#aRestartQuotesTheRetriedReadingItReplaced@the replaced reading the caller hands in, so the predicate derives it from the restart own name and quotes the attempt before the retry — a reading the restart was never handed — in place of the findings the run paid a session for (issue #1045)@s|^  \[ -n "\$first" \] \|\| return 0$|  first="${report%-restart-retry.md}"; first="${first%-restart.md}.md"|'
  '1045.2@-@tools/loop/review-arm.sh@run#aRetriedRestartQuotesTheReadingItRetried@the reading a retry of a restart replaced, so the retry records the attempt before the restart and the file quotes a reading the retry was never handed while the restart own report is dropped (issue #1045)@0,/^      review_replaced_report="\$reviewer_report"$/s|^      review_replaced_report="\$reviewer_report"$|      :|'
  # 1046.x — the findings quote is cut at the line boundary the part cap falls on (issue #1046): `head -c` keeps a
  # partial line at the cap and `sed '$d'` then dropped the last retained line **whatever it held**, so a cap that
  # landed on a newline lost a whole `BLOCKING:`/`NOTE:` line of the reading while the `[LOOP-CUT: …]` marker under
  # it accounted for nothing. The record drops the line the cap ends as well — the unconditional last-line drop this
  # item removed — and `evidence#aCutAtTheCapKeepsEveryWholeLine` is the case that must notice.
  '1046.1@-@tools/loop/evidence.sh@evidence#aCutAtTheCapKeepsEveryWholeLine@the line the cap ends, so the quote drops the last finding line it kept whatever byte the cap stopped on — the unconditional last-line drop this item removed (issue #1046)@s|head -n "\$kept"$|head -n "$((kept - 1))"|'
  # 1085.x — a refusal buys the round after it only when it **named** a finding (issue #1085): the count is the
  # reviewer's claim about its own grading and the `BLOCKING:` line is the finding a worker pass can act on. Every
  # `VERDICT: FAIL` report in the archive carries one, at line start or wrapped in the emphasis #1042's round
  # 1-restart writes its finding with, so the parser reads the line whatever markdown wraps it. The record removes the
  # guard, so a report that stated a count and named nothing is given a round again and
  # `run#aReviewThatNamedNothingTakesNoSecondRound` is the case that must notice.
  '1085.1@-@tools/loop/review-arm.sh@run#aReviewThatNamedNothingTakesNoSecondRound@the guard that lets a refusal which named no finding end the rounds, so a report that counted a finding it never wrote spends a second bound on nothing (issue #1085)@s|^  if \[ "\$(blocking_findings "\$reviewer_report")" -eq 0 \]; then$|  if false; then|'
  # 924.x — the round the reviewer is handed is bounded (issue #924), and the cap is the half a case sees from the
  # outside: with it removed the bounded round hands the whole part again, the item's state records no cut and the
  # report prints the constant for a run nothing was cut from. One record, one invariant.
  #
  # A second record for the index's own write (`} > "$cut_file"` → `> /dev/null`) was written twice and dropped twice:
  # `--check` confirmed the expression applies, yet the case stayed green in this harness and in a hand-run of the driver
  # against a mutated engine copy. The mechanism was in the case, not in the harness, and it was two lines: the message
  # beside the `[ -f "$diff" ]` check read `fail 'the round's diff was not written'`, whose apostrophe closes the quoted
  # string, so every line from the `[ -f "$cut" ]` check to the state assertions was folded into one command's argument
  # list and never ran; and once the fold was closed, the assertion that names the cap read the prompt for a line only
  # the index carries. Both are repaired, so `924.2` is that record: `--only 924.2` over the case as it stood printed
  # `not-noticed: 1`, and over the case as it now stands `red-when-mutated: 1` (issue #924).
  '924.1@-@tools/loop/evidence.sh@prompt#reviewerInputsAreBoundedAndTheCutIsNamed@the cap itself, so a round over the recorded size hands the whole part again and the item state records no scale for the report to print (issue #924)@s#^  \[ "$cap" -gt 0 \] || return 0$#  return 0#'
  '924.2@-@tools/loop/evidence.sh@prompt#reviewerInputsAreBoundedAndTheCutIsNamed@the index the round reads by path, so a cut round is handed a head whose remainder is named nowhere and a prompt pointing at a file that was never written (issue #924)@s#^  } > "$cut_file"$#  } > /dev/null#'
  # 925.x — the rule the worker prompt stated and nothing counted is a measured bound with a refusal arm (issue #925):
  # the second read of a path one child was handed is counted every time, and the arm `LOOP_REPEAT_READ` records picks
  # what it is answered with. Over the run behind that issue 2 167 of 2 987 reads (72.5 %) were a second read of a path
  # the item already had, and `#872` read four paths 283 to 295 times each across 226 turns — the advisory lost, so it
  # became a count and an arm. One record per half: the arm that withholds (`925.1`), the line that counts (`925.2`), the
  # guard that serves a read the child was never handed (`925.3`), the earlier result the refusal cites (`925.4`), the arm
  # the record names (`925.5`), the adapter export (`925.6`) and its fallback (`925.7`), the record the count is read from
  # (`925.8`), the anchor that keeps a withheld repeat out of the count (`925.9`), the null that is not a zero (`925.10`),
  # and the trend that prints it (`925.11`).
  '925.1@-@../pi-trim-result.mjs@repeat#aRepeatReadIsCountedAndTheRefusalArmWithholdsIt@the arm that withholds a second read, so the bound the rule declares hands every repeat over and counts what it said it would refuse@s|^    if (arm !== "refuse" \|\| !entry.handed \|\| read.shell) return { text, entry, refused: false };$|    return { text, entry, refused: false };|'
  '925.2@-@../pi-trim-result.mjs@repeat#aRepeatReadIsCountedAndTheRefusalArmWithholdsIt@the line a counted second read leaves, so the rule fires and no record says it did — the figure the report prints stays empty (issue #925)@s|^        appendFileSync(record, repeatReadRecordLine(tool, read.turn, arm));$|        void 0;|'
  '925.3@-@../pi-trim-result.mjs@repeat#aRepeatReadIsCountedAndTheRefusalArmWithholdsIt@the guard that serves a read of a path this child was never handed, so the refusal names a range the child does not hold (issue #925)@s|^    if (arm !== "refuse" \|\| !entry.handed \|\| read.shell) return { text, entry, refused: false };$|    if (arm !== "refuse") return { text, entry, refused: false };|'
  '925.4@-@../pi-trim-result.mjs@repeat#aRepeatReadIsCountedAndTheRefusalArmWithholdsIt@the earlier result the refusal cites, so the line names the range of the read it is refusing instead of the one the child can ask for (issue #925)@s|^    return { text: repeatReadNotice(key, entry.lines, entry.turn, entry.size), entry, refused: true };$|    return { text: repeatReadNotice(read.path, resultLines(text), read.turn, text.length), entry, refused: true };|'
  '925.5@-@../pi-trim-result.mjs@repeat#aRepeatReadIsCountedAndTheRefusalArmWithholdsIt@the arm the record line names, so a counted read and a withheld one leave the same line and no reader can tell which arm answered it (issue #925)@s|turn=\${turn} arm=\${arm}|turn=\${turn} arm=measure|'
  '925.6@-@../pi-child-events.sh@adapter#theChildIsStartedWithTheRepeatReadArm@the export of the recorded arm, so the child applies a value the adapter chose and a configuration that records refuse is counted and served (issue #925)@s|^export LOOP_REPEAT_READ="\$repeat_arm"$|export LOOP_REPEAT_READ="measure"|'
  '925.7@-@../pi-child-events.sh@adapter#theChildIsStartedWithTheRepeatReadArm@the fallback a word this rule does not declare takes, so a key nobody wrote hands the child the arm that withholds and a run is broken by its own configuration (issue #925)@s|\*) repeat_arm=measure|*) repeat_arm=refuse|'
  '925.8@-@tools/loop/state-readers.sh@report#theRuleRecordsTheSecondReadsItCounted@the record the count is read from, so an item that repeated two paths records that it repeated none (issue #925)@s|^    repeats_json=\$(repeat_reads "\$(dirname "\$events")/tool-result-trims.log")$|    repeats_json=$(repeat_reads "$(dirname "$events")/item.log")|'
  '925.9@-@tools/loop/state-common.sh@report#theRuleRecordsTheSecondReadsItCounted@the anchor that keeps a replaced repeat out of the count, so the volume a repeat withheld is counted as a read the rule made (issue #925)@s|^  n=\$(grep -c '\''^LOOP-TOOL-RESULT-REPEAT-READ: '\'' "\$file" 2>/dev/null) \|\| true$|  n=$(grep -c '\''LOOP-TOOL-RESULT-REPEAT'\'' "$file" 2>/dev/null) \|\| true|'
  '925.10@-@tools/loop/state-readers.sh@report#theRuleRecordsTheSecondReadsItCounted@the null a record that was never read keeps, so an item whose directory holds no record records a counted zero and the report names a run that counted none (issue #925)@s|repeats_json=null|repeats_json=0|'
  '925.11@-@tools/loop/report.sh@report#theRuleRecordsTheSecondReadsItCounted@the clause that says the figure is the count of the rule, so the trend prints a number naming neither the rule nor what it counted (issue #925)@s|counted by the repeat-read rule|taken as given|'
  # 1478.x — a ranged read of lines the child was never handed is served, and the refusal names the range and size the
  # child actually holds after the bound cut it, not the raw file (issue #1478). The first record drops the guard that
  # serves the undelivered range, so the range the child asks for is refused; the second quotes the raw file's lines in
  # the notice, so the pointer sends the child to re-read what it cannot.
  '1478.1@-@../pi-trim-result.mjs@repeat#aRangedReadOfUndeliveredLinesIsServed@the guard that serves a ranged read of lines the child does not hold, so the refusal names lines the child never received (issue #1478)@s|^    if (ranged && entry.handed && !rangesCovered(entry.ranges, read.range)) return { text, entry, refused: false };$|    if (false) return { text, entry, refused: false };|'
  '1478.2@-@../pi-trim-result.mjs@repeat#aRangedReadOfUndeliveredLinesIsServed@the delivered line count the refusal cites, so the notice names the raw file lines rather than the range the child holds (issue #1478)@s|^        step.entry.lines = delivered;$|        step.entry.lines = resultLines(block.text);|'
  # 976.1 — the arm the configuration records is the one that withholds (issue #976). The two arms and the adapter's
  # export were already there (#925); what the tree recorded was `measure`, and the archive's own number held at a median
  # of 66 % of an item's file reads being a second read. The record rewrites the one line back to `measure`, which is
  # the state the case was written red on, so it proves the case notices the recorded value rather than the arm's code.
  '976.1@-@tools/loop/loop.conf@adapter#theRecordedRepeatArmIsRefuse@the recorded arm, so the value the file holds is the arm that serves a second read and two thirds of the text a child was handed is text the item already had (issue #976)@s|^LOOP_REPEAT_READ=refuse$|LOOP_REPEAT_READ=measure|'
  # 989.x — the arm bounds what a repeat is answered with, and nothing bounded how often one path may be asked (issue
  # #989): `#943` asked for `.pi/issue-loop/items/943/gate.log` 2 372 times over 245 turns and was ended at the context
  # bound with that one path as the cause, 65 % of the run's duplicate reads. The count bound is the value the adapter reads
  # out of `loop.conf` and the extension — so the record mutates the recorded value, and a configuration that records `0`
  # refuses no read at any count, which is what the case drives.
  '989.1@-@tools/loop/loop.conf@adapter#aPathIsRefusedAfterItsRepeatBound@the count bound one path is refused after, so a child that will not accept the notice can ask for the same log without end and pay for what the rule withheld with the turns it asked again (issue #989)@s|^LOOP_REPEAT_READ_REFUSALS=[0-9][0-9]*$|LOOP_REPEAT_READ_REFUSALS=0|'
  # 927.x — the phase answer's identity is printed before anything the bound may cut, and every path it carries is
  # relative to one `ROOT:` line (issue #927): the same case passed on a short project root and was red in every
  # worktree, because the head was absolute paths and the cut landed inside the `PACKAGE:` line. One record per half —
  # the order (927.1) prints the checklist at the head again, so the bound the case pins runs out before the
  # fingerprint, and the relative form (927.2) prints each path under the root with the root again, so the answer
  # carries the root once per path and spends the bound on a prefix every reader of it already holds.
  '927.1@-@tools/loop/phase.sh@phase#theIdentitySurvivesTheBoundOnAnyRoot@the order that prints the package'"'"'s identity before the checklist, so a cut takes the fingerprint and the path that names the package and the answer names no work package (issue #927)@s|^  printf '"'"'ROOT: %s · a path under it is printed relative to it\\n'"'"' "\$LOOP_ROOT"$|  printf '"'"'%s\\n'"'"' "$section"|'
  '927.2@-@tools/loop/phase.sh@phase#theIdentitySurvivesTheBoundOnAnyRoot@the relative form of a path under the root, so every path carries the root again and the bound is spent on a prefix the reader already holds (issue #927)@s|\${1#"$LOOP_ROOT"/}|$1|'
  # 928.x — a case's wait for the run it signalled is derived from the pool's width and not from the host (issues #928,
  # #949): the 300-tick ceiling was a fact about the run, spent as one about the machine, so a host carrying sibling
  # suites stretched the run's own one-second operations past it and the HUP case reported a trap bug that did not
  # exist; and #928's answer — ten times the staging the case itself measured — multiplied a figure the load had already
  # stretched and ran out at 102 s with nothing recorded. Two records, one per invariant: the pool's width is what is
  # removed, so every host waits the figure a quiet host needs whatever the suite's pool; the state-driven wait itself
  # is what 928.2 keeps.
  '928.1@-@tools/loop/tests/loop-cases.sh@run#theStopWaitIsDecidedByTheStateTheRunWrites@the pool width, so a case in a pool of sixteen waits the 30 s priced on a quiet host and the run end is answered before the host has finished it — the loaded host this issue is about (issue #949)@s#^  printf '"'"'%s'"'"' \$(( STOP_WAIT_TICK_FLOOR \* workers ))$#  printf '"'"'%s'"'"' $STOP_WAIT_TICK_FLOOR#'
  # 928.2 is the teeth the wait must keep: the trap the case's signal reaches is removed, so the run genuinely never
  # stops and the case must still red — with a wait that answered 0 without waiting (or a deadline that never
  # arrived) it would go green over a run that took no signal at all.
  '928.2@-@tools/loop/run.sh@run#aHupEndedRunRecordsItsStopAndUnpicksItsItem@the trap a signalled run answers HUP with, so the run goes on instead of stopping and only the deadline the case keeps for itself can answer it (issue #928)@s|^trap '\''on_signal 129 HUP'\'' HUP$|trap '\'': '\'' HUP|'
  # 883.x — the report states what the state records, instead of re-deriving it (issue #883). `report.sh` read 47
  # figures back out of text the run had already written — the note's branch, the paths after a refusal's
  # `onto the base:`, a window dated from the clock the report happened to run at — so a report printed a landing, or
  # a span, that the run's own record did not hold. Two records here: the window is read from the recorded stop, and
  # the refused landing from the refusal the run wrote.
  '883.1@-@tools/loop/report.sh@report#theTrendBlockNamesTheGateShareAndTheOutsideWindow@the window read as the clock since the run started instead of the stop the state recorded, so a run reports a span no record holds and the figure dates itself from the moment the report ran (issue #883)@s|--argjson window "\${window_secs:-null}"|--argjson window "$(( $(date +%s) - ${run_epoch:-0} ))"|'
  '883.2@-@tools/loop/report.sh@report#theRefusedLandingIsReadFromTheRecord@the refused landing read back out of the note the block quoted rather than the refusal the run recorded, so the branch and the paths a caller is handed are a second reading of prose (issue #883)@s|^  if \[ "$refusal_kind" = record \]; then$|  if false; then|'
  '883.3@-@tools/loop/state-item.sh@report#theRefusedLandingIsReadFromTheRecord@the arm that writes a refusal the run handed to its item, so the branch and the paths a block was given are recorded as no refusal at all and the report re-derives them from the note (issue #883)@s|^  if \[ -n "$merge_refused_branch" \]; then$|  if false; then|'
  # 883.4 and 58.2 stood here and were removed with the run-level refusal case (issue #1124): that case measured a
  # refusal whose paths were still standing in the project's tree, and the round now takes them back
  # before it ends (#1098), so the refusal it drove no longer exists. The refusal itself is measured where it is
  # decided — `worktree#theRefusalNamesThePathsTheRecordCarries` hands `merge-item` the paths of the item's own record
  # and reads the `onto the base:` list back — and the reading ends 883.2 and 883.3 still pin the record on the
  # report's side. No mutation is recorded for the removed case: a record whose case the suite does not hold is a
  # red `--check`, not a reading.
  # 920.x — the epic a run's items belong to, one record per hop the fact takes (issue #920): the screen's own record,
  # the queue the writer reads it out of, the item's record, and the line the report groups by. Each is a place a
  # later edit can drop the field while every other figure the record carries stays intact — which is exactly the
  # shape the issue measured, where six children of one epic recorded `skipped` and no field said so.
  '920.1@-@tools/loop/prescreen.sh@prescreen#theScreenRecordsTheItemsEpic@the epic the screen writes beside the class, so the tracker'"'"'s parent link is read and thrown away and the queue holds no epic for any child (issue #920)@s#^     parent:(if \$parent == "" then null else (\$parent | tonumber) end),$#     parent:null,#'
  '920.2@-@tools/loop/state-queue.sh@prescreen#theScreenRecordsTheItemsEpic@the queue projection that keeps the epic beside the class, so a screen that records it still hands the run a queue without one and the item'"'"'s own record cannot name its epic (issue #920)@s#rank, gates, pinned, parent, rework}#rank, gates, pinned, rework}#'
  '920.3@-@tools/loop/state-item.sh@prescreen#theScreenRecordsTheItemsEpic@the field the writer copies out of the queue into the item'"'"'s record, so the epic is in the queue and in no record the report can group by (issue #920)@s#parent:(if \$p == "" then null else (\$p | tonumber) end)#parent:null#'
  '920.4@-@tools/loop/report.sh@report#theRunGroupsItsItemsByEpic@the grouping the line is, replaced by a group per item, so a run of six children of one epic prints six groups of one and the epic'"'"'s spend is never summed (issue #920)@s#(\$kids | group_by(.parent)#(\$kids | group_by(.issue)#'
  # 921.1 — a red the run's base already carried is not the item's (issue #921). Five items of the run of
  # 2026-11-14T17:40:09Z (`#867`, `#868`, `#878`, `#881`, `#883`) went red at a step no change of theirs touched, and the
  # step had been red on `main` since before the run's base, so the run's green rate read as the changes' fault. The
  # subtraction is the one arm: with it gone the pre-flight's record is read and ignored, the carrier step is counted
  # again, the gate exits 1 and no `LOOP-GATE-BASERED` line names what was subtracted — the case's first half asserts
  # all three, so the record reds it for the right reason rather than for a line that moved.
  '921.1@-@tools/loop/gate.sh@gate#aBaseRedStepIsSubtractedAndNamed@the subtraction of the step-and-case pairs a base already red for, so a carrier the change never wrote goes back into the item tally, the gate exits red on it and no line names what left (issue #921)@s|^      if \[ -n "$base_red_json" \] && base_red_had "$cmd"; then$|      if false; then|'
  # 944.x — the step's base state is measured when the gate first needs it (issue #944). Two halves, one per invariant:
  # a gate that no longer measures the step leaves the base's red in the item's tally, and a gate whose record cannot be
  # read from the worktree it works in measures nothing — the second is the half that made #921's subtraction a no-op
  # for every gate ever run (the live run's record held `run.baseRedUsed: null`). Each record removes only its own arm,
  # so the case reds on the assertion that arm is about.
  '944.1@-@tools/loop/gate.sh@gate#theBaseStateIsMeasuredWhenTheGateFirstNeedsIt@the measurement a gate takes of the step it has just found red, so a red the base already carried is charged to the item again, no `LOOP-GATE-BASERED-MEASURE` line names the step and no record is written for the next gate (issue #944)@s,measure_step_base "$cmd" || true,:,'
  '944.2@-@tools/loop/lib.sh@gate#theBaseStateIsMeasuredWhenTheGateFirstNeedsIt@a worktree of the run'"'"'s own repository as a tree the run'"'"'s state belongs to, so a gate run in the item'"'"'s worktree resolves no record and measures nothing — the state the gate writes and the next gate reads is gone (issue #944)@s|^  case "$1" in "$main"/[*]) return 1 |  case "$1" in "$main"/[*]) return 0 |'
  # 934.1 — the file-set leg is worth what the file it scopes by owns (issue #934). The leg was pointed at
  # `tools/loop/state.sh`, which owns 39 of the 401 declared records, and the harness runs each record twice, so the
  # leg spent its own `timeout 900` before the selection finished and the step was red on every delta. The record
  # points the leg back at that file, so the case that holds the pick to the declaration reds for the right reason
  # rather than for a line that moved.
  '934.1@-@tools/loop/tests/loop-mutations-selftest.sh@mutation#theFileSetLegScopesByTheCheapestFile@the file the file-set leg scopes by, pointed back at the file that owns 39 of the declared records, so the leg spends its own bound proving a selection two records prove as well (issue #934)@s|^scoped_file="tools/loop/evidence-check.sh"$|scoped_file="tools/loop/state.sh"|'
  # 934.2 — the other arm: a pick the declaration gives one record to is a set of one, and the leg would report a file
  # set it never proved. The case has to name that rather than read it as a set, so the file it scopes by is pointed at
  # a file one record names — a green leg over a selection of one is the silent half of the same lie.
  '934.2@-@tools/loop/tests/loop-mutations-selftest.sh@mutation#theFileSetLegScopesByTheCheapestFile@the file the file-set leg scopes by, pointed at a file the declaration gives one record to, so the leg would run a set of one and the case names that instead of reading it as a set (issue #934)@s|^scoped_file="tools/loop/evidence-check.sh"$|scoped_file="tools/loop/prompts/pre-gate-review.md"|'
  # 885.1 — the gate a cut runs on the work it keeps (issue #885). The arm is the whole of the change: a cut that keeps
  # work ends with the gate's result beside it only because the run starts that gate on the tree the ended child left,
  # and a cut that skips it is the defect the item was filed from — a resume action on 38.0 Mtok of work nobody had run
  # anything against. The case holds the run's own gate as a stub, so the mutation's line removes the only thing that can
  # have started it.
  '885.1@-@tools/loop/run.sh@run#aCutRunsItsGateOnTheKeptWork@the gate the cut arm runs on the work it keeps, so a cut ends with no result measured about the tree it keeps (issue #885)@s|^      gate_the_kept_work "\$issue" "\$item_dir"$|      : # the mutation gates nothing|'
  # 1266.1 — the run's handle on the gate it started on the work a cut keeps (issue #1266). That gate is a job of the
  # run's own shell in a group of its own only because `on_exit` ends that group, and the item then records the bound
  # beside the log the gate was writing. The mutation removes the one call that ends it, so a run ended inside its gate
  # leaves the gate standing, and the case's own reading of the process table is the only thing that names it.
  '1266.1@-@tools/loop/run.sh@run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound@the call that ends the gate a cut started, so a run ended inside that gate leaves it writing a log nothing reads (issue #1266)@s|^    loop_end_group "\$cut_gate_pid"$|    : # the mutation ends no gate|'
  # 916.1 — a step that names its failing tests reports a failure, not an environment fault (issue #916). The gate
  # read a suite's numbers out of the summary shape this tree's own shell suites print, so a JVM test task — which
  # prints `<class> > <case> FAILED` per failing case and no summary at all — was tallied as one error whatever it
  # had broken. The record removes the reading of those lines, so the two cases the step named are none again and the
  # case's own numbers are the only thing that can notice it.
  '916.1@-@tools/loop/gate.sh@gate#aTestFailureIsAFailureNotAnError@the failing cases a step names, read as its failures where it printed no summary, so a change that broke a test reads as an error again@s|^  if \[ "\$rc" -ne 0 \] && \[ "\$f" -eq 0 \] && .*; then$|  if false; then|'
  # 916.2 — the eliminated half, reintroduced (issue #916). `finish_step` carried a second arm that counted
  # `AssertionError` text as a failing case, so a step whose stream named no `<class> > <case> FAILED` line was
  # tallied one failure instead of #268's error. With that reading standing in for the per-test one, the shape the
  # new case prints reads `failures=1 errors=0` again and the case's own line is what names it.
  '916.2@-@tools/loop/gate.sh@gate#aLoneAssertionErrorIsNotACase@the AssertionError text counted as a failing case again, so a step that named no case is tallied one failure and the error #268 made it is lost — the reading this change deletes, standing in for the per-test one@s|\^\[\^\[\:space\:\]>\]\[\^>\]\* > \.\* FAILED\[\[\:space\:\]\]\*\$|^[[:space:]]*java[.]lang[.]AssertionError|'
  # 954.1 — the clause that says the round is one process with nobody to ask (issue #954). The contract stated the
  # answer's tail and nothing about the round being non-interactive, so a child read `reviewer.md` as a document to
  # summarise and answered `Pick: (1) run review, (2) summary done, (3) edit prompt. Awaiting answer.` — four rounds of
  # the run of 2026-11-17T10:58Z did, twice per item, and the byte-identical retry asked the same question again. The
  # record re-opens the permission the clause removes, which is the reading the round had before it landed; the
  # pre-gate round inherits the same file, so one record stands for both rounds' clause.
  '954.1@-@tools/loop/prompts/reviewer.md@prompt#reviewerCarriesTheEightItems@the clause that says the round is non-interactive, so a child answers the round with a question the run reads as a cut-short answer (issue #954)@s|never ask a question|feel free to ask a question|'
  # 965.1 — the exception that clause carries (issue #965). #954's clause forbade any question of the round's own,
  # and the contract the same file states (its output contract, `LOOP-DECISION` on a refusal) requires a refusal to end
  # with that line, so the clause landed with an exception — and nothing asserted it: the clause's three phrases stay
  # green with the sentence deleted, which leaves the reviewer told never to end on the one line the shipped
  # requirement (`agent-issue-loop`/"A review round is non-interactive, and a question is a cut-short answer")
  # demands of a refusal, the defect issue #894 measured. The record deletes the sentence, so the exception is
  # falsified by a record rather than trusted.
  '965.1@-@tools/loop/prompts/reviewer.md@prompt#reviewerCarriesTheEightItems@the exception that leaves a refusal its LOOP-DECISION line to the contract it points at, so the clause forbids the line the contract requires of every refusal (issue #965)@/^the `LOOP-DECISION` line a refusal owes is part of that contract/,/^you are putting to anyone[.]$/d'
  # 917.x — the cases file's own hunks name the cases they sit in (issue #917). Two invariants, one per record: a
  # hunk inside a case body owes that case and not the 853-883 s whole set (#890, #861), and a hunk no case body
  # holds — a shared helper — still owes the whole set. 917.1 puts the leg back whole, so both stub cases run where
  # the case body's hunk names one; 917.2 removes the guard that keeps a narrowing with no declared case whole, so
  # the delta resolves to no case at all and the driver refuses it (exit 2) where the whole set was owed.
  '917.1@-@tools/loop/tests/loop-selftest.sh@driver#aHunkInACaseBodySelectsThatCaseOnly@the case file'"'"'s hunks narrowing the leg to the cases they sit in, so a delta that adds a case pays the whole suite from the base again (issue #917)@s|^      from_git_narrowed=1$|      from_git_narrowed=0|'
  '917.2@-@tools/loop/tests/loop-selftest.sh@driver#aHunkOutsideEveryCaseBodyOwesEveryCase@the guard that keeps a leg whole when no hunk of the cases file lands in a declared case, so a hunk in a shared helper narrows the selection to nothing and the driver refuses it instead of owing every case (issue #917)@s|^    if \[ -n "\$kept" \]; then$|    if true; then|'
  # 931.1 — the item's number read against the open set (issue #931). Two sessions wrote a change for one item, and
  # the archive of the second replaced the requirement the first modified, so the first then failed
  # `openspec validate --strict` with no sign of why. The pre-screen is the caller that refuses the item before a
  # branch is cut; the record takes the reading of that finding out, so the item is queued and worked and the case's
  # own refusal is the only thing that can name it.
  '931.1@-@tools/loop/prescreen.sh@prescreen#anIssueTwoOpenChangesNameIsRefused@the finding the screen reads for the item'"'"'s number, so an item whose number two open changes carry is queued and worked — the collision this change exists to find (issue #931)@s|^    collision=.*|    collision=""|'
  '963.1@-@tools/loop/tests/loop-cases.sh@driver#aCallInPipelinePositionIsARead@the list separator that opens a command, so a stage of a pipeline is a call of the name instead of the last word of the command before it (issue #963)@s#" SEP ", line)#" XSEP ", line)#'
  # 936.1 — the count of cut rounds read back beside the rate (issue #936). The scale a cap cut from a round's input
  # reached the item's record and the report's per-item line (#924) and no line totalled it, so a round that decided on
  # 59 % of its diff and one that read all of it printed the same rate: the run of 2026-11-15T19:32:41Z printed
  # `5/5 first rounds passed` while six of its eleven items had a round cut. The record empties the one figure that
  # names them, so the parenthetical the case asserts is what can say the run was cut at all.
  '936.1@-@tools/loop/report.sh@report#aCutRoundIsCountedBesideTheRate@the count of rounds whose input the cap cut, printed beside the rate, so a round handed 59 % of a part reads as one that read all of it (issue #936)@s#^  def cut_note: .*$#  def cut_note: "";#'
  # 959.1 — row 5 of the eligibility gate names a measure (issue #959). The row read `it fits one capability delta and
  # one change (bounded files)` and named no measure, so `too-wide` was a judgement each child took from scratch: the
  # run of 2026-11-17T10:58Z spent 8.29 Mtok on six refusals and 78.7 Mtok (65.4 %) on the four items the same gate
  # admitted onto one 4 379-line engine file, each of which ended `blocked` on the change not fitting one child. The
  # record removes the bound the count is read against, so the census prints a number nothing compares and the row is
  # an estimate again.
  '959.1@-@tools/loop/prompts/worker.md@prompt#theTooWideRowCountsTheSurfaceBeforeTheVerdict@the bound row 5 reads its census against, so the count Phase A took is compared with nothing and the verdict is a judgement again (issue #959)@s|no more than a tenth of the turns|no more than the turns|'
  # 938.1 — the container as a unit (issue #938). The screen refused a container and refused each child that awaits a
  # decision, and nothing joined the two, so a child of a container the run could not advance was handed a slot it
  # could not return: the run of 2026-11-15T19:32:41Z spent 51.3 of its 175.0 Mtok on two epics that closed nothing.
  # The record empties the arm that reads this run's own cut, so a container that already spent its slot is screened
  # exactly as before and its children are queued again.
  '938.1@-@tools/loop/prescreen.sh@prescreen#aContainerCutAtABoundTakesNoFurtherSlot@the arm that reads the child a bound ended, so a container that already spent its slot this run takes no further one (issue #938)@s#^        | if \$cutChild != null then$#        | if false then#'
  # 983.1 — the reading a block owes a child that wrote the caller's tree (issue #983). The record drops the clause
  # that names the difference from both arms that read an empty tree, so the reason says "nothing was committed" of
  # an item whose work stands in the project's own tree with no path named anywhere — the reading item #894 of the run
  # of 2026-11-20T09:58:14Z carried as `LOOP-OUTSIDE-WRITE-FIRST: … M tools/loop/layout.tsv; …` and the caller's tree
  # still holds. `run#anEmptyTreeWithAnOutsideWriteNamesThePaths` is the case that must notice.
  '983.1@-@tools/loop/core/Classify.java@run#anEmptyTreeWithAnOutsideWriteNamesThePaths@the clause that names the caller'"'"'s tree and the paths the run recorded, so an item whose child wrote the project'"'"'s own tree is reported as one that committed nothing (issue #983)@s|+ v(f, "write_clause");|+ "";|'
  # 991.x — the reading a reason that names one child gets (issue #991). The stop at the bottom of the run names
  # `$last_child` and appends the clause, and the clause's default order prefers the change child's reading, taken
  # around a different child than the sentence speaks of. One record per half: the argument that hands the stop that
  # child's own reading, and the guard that keeps an empty reading from falling back to another child's.
  '991.1@-@tools/loop/run.sh@run#aStopThatNamesAChildReadsThatChildsOwnWrite@the argument that hands the stop the reading taken around the child its sentence names, so a change child%ss write is reported under the gate child%ss name (issue #991)@s#item_outside_write_clause "${outside_write_note:-}"#item_outside_write_clause#'
  '991.2@-@tools/loop/evidence.sh@run#aStopWhoseChildWroteNothingGetsNoClause@the guard that keeps a passed reading from falling back to another child%ss, so a child that wrote nothing outside its tree is given the change child%ss difference under its own name (issue #991)@s|^  if \[ "\$#" -gt 0 \]; then$|  if false; then|'
  # 892.x — the split's own rules (issue #892): the layout table's bound, the owner each function belongs to, the
  # shared-name declaration, the declared source order, a call that reads a file sourced later, and the selection a
  # delta's file set produces. Each mutates the file the rule lives in — the table for the first, the engine for the
  # rest — because a rule read by a case over the tree cannot be reached by mutating a fixture.
  '892.2@-@tools/loop/run.sh@driver#anOwnedFunctionIsInItsOwnersFile@a function the table gives to another file, defined in the entry, so a body the move left behind is not a diff a reader can see (issue #892)@s|^#!.*|#!/usr/bin/env bash\nchild_cap() { :; }|'
  '892.3@-@tools/loop/child.sh@driver#theSharedNamesAreDeclared@a second definition of a name `lib.sh` already assigns, so two files own one name and the declaration the table carries stops being the set the engine shares (issue #892)@s|^#!.*|#!/usr/bin/env bash\nprogress() { :; }|'
  '892.4@-@tools/loop/run.sh@driver#theSourceOrderIsDeclared@the entry%ss `child.sh` source line, replaced by a second `evidence.sh`, so the chain the table declares and the chain the entry loads part company and a call to the last file reads as one to a file loaded twice (issue #892)@s#^source "\$here/child.sh"$#source "$here/evidence.sh"#'
  '892.5@-@tools/loop/evidence.sh@driver#aCallToALaterFilesFunctionFails@a call to `child.sh`%ss `child_cap` from a file the entry sources before it, so a function is read before the file that defines it is loaded (issue #892)@s|^#!.*|#!/usr/bin/env bash\nchild_cap|'
  '892.6@-@tools/loop/tests/loop-selftest.sh@driver#theSelectionFollowsTheOwner@the guard a file set that names nothing is answered by, so every case is selected for every delta and the declaration the split exists to narrow selects the whole suite again (issue #892)@s#^  \[ "\$only_files" = " " \] && return 0$#  return 0#'
  # 980.1 — the environment a step is measured in (issue #980). The gate handed the step its own environment, so a step
  # that runs the loop's own suite ran with the item session facts in it: on the leg
  # `tools/loop/tests/loop-selftest.sh --from-git {base}` the base tree answered a read with `LOOP-ALREADY-READ` (211
  # characters where 6 000 arrive) and a nested gate could not measure because `LOOP_BASE_RED=off` told it not to,
  # 859–944 s at every one of the six bases the run's log holds and red at each. The record drops the removal, so the
  # step is handed the ledger, the session name, the bound, the arm, the record, the stream and the switch again, and
  # `gate#aStepIsNotHandedTheItemsSession` is what must notice.
  '980.1@-@tools/loop/gate.sh@gate#aStepIsNotHandedTheItemsSession@the removal of the item session facts from the environment a step is measured in, so a measured suite runs with the ledger, the session name, the result bound and the base-red switch of the child that started the gate (issue #980)@s|^  ( unset "${item_session_vars\[@\]}"$|  ( : # the mutation hands the step the gate session environment|'
  # 1005.1 / 1005.2 — the two ranges the wrapper prints (issue #1005). A section list answered "which headings does
  # this document have" and nothing answered "read that one", so the routed child paged the file instead: over 47
  # items 2 224 `sed` calls over the nine most-read paths, `sed -> sed` in 46 of them. Each mode has its mutation here —
  # one never ends a section at the document's next heading of its own level, the other prints the whole suite for a name.
  '1005.1@-@../look.sh@look#aSectionIsPrintedAndTheOtherSectionsAreNot@the end of a section at the document'"'"'s next `## ` heading, so the section read runs on into the sections beside it and the answer carries two of them (issue #1005)@s|^      if (on) on = 0$|      if (on) on = on|'
  '1005.2@-@../look.sh@look#aCaseIsPrintedByItsName@the name a `--case` reads, so every line of the suite opens a case and the whole file arrives for one name (issue #1005)@s|^    \$0 ~ ENVIRON\["pat"\] { on = 1; hits|    { on = 1; hits|'
  # 1002.1 — the third rule over a tool result: the bound and the repeat decide what enters the context, and this
  # rule takes out what has stood there too long (issue #1002). The record removes the age comparison, so a
  # result is stubbed the turn it arrives instead of after the recorded number of turns, and
  # `trim#aResultOlderThanTheAgeIsStubbedAndNamed` is what must notice.
  '1002.1@-@../pi-trim-result.mjs@trim#aResultOlderThanTheAgeIsStubbedAndNamed@the comparison that keeps a young result in the request, so every result is stubbed the turn it arrives and a child that has just been handed a section reads a line about it (issue #1002)@s|      if (age < turns) return message;|      if (false) return message;|'
  # 1477.1 — the fourth request rule: three consecutive single-call assistant turns carry a batch nudge line, and a
  # two-call turn breaks the chain (issue #1477). The record removes the threshold comparison, so any transcript is
  # nudged, including the two-call and broken-chain requests, and `repeat#aThirdSingleCallTurnAddsTheNudge` must notice.
  '1477.1@-@../pi-trim-result.mjs@repeat#aThirdSingleCallTurnAddsTheNudge@the threshold that keeps a short or broken single-call chain from being nudged, so a two-call turn is answered with the batch nudge and the record line the case counts is written too (issue #1477)@s|  if (streak < turns) return null;|  if (false) return null;|'
  # 1009.1 — the key a read is measured by: the read tool's path and a shell range read are one entry under the
  # worktree's root, so a path typed absolutely and the same path typed relatively collide (issue #1009). The record
  # undoes the normalisation, so the two spellings are two keys again and the case that reads the file twice must notice.
  '1009.1@-@../pi-trim-result.mjs@repeat#aPathUnderTheWorktreeIsOneKeyInTwoSpellings@the key a read is measured by, so an absolute and a relative spelling of one path are two first reads and the repeat the rule exists for is served whole (issue #1009)@s|    if (absolute.startsWith(`${root}/`)) return absolute.slice(root.length + 1);|    if (absolute.startsWith(`${root}/`)) return absolute;|'
  # 1009.2 — the feed: a shell range read (`sed -n 'N,Mp' <path>`) enters the tally as the range it read, and the
  # record makes that reader return nothing, so 5 211 ranged shell reads in the archive stay invisible to the rule.
  '1009.2@-@../pi-trim-result.mjs@repeat#aShellRangeReadFeedsTheTally@the reader that turns a shell range read into a ledger entry, so the shell reads the rule was widened for are never counted and the tally a report reads is short by every one of them (issue #1009)@s|  const match = SED_RANGE.exec(command);|  const match = null;|'
  # 1009.3 — the suite's own environment: the driver drops the run's roots before the first case, so a case asserts the
  # path it typed. The record puts a no-op in place of the `unset`, and the case's nested run — the same root exported —
  # is then answered with the relative spelling, the shape that turned item #1018's gate red on a green tree
  # (2026-11-22). The same line is the only drop of the run's state file, so the record reddens the arm that holds that
  # root too (issue #1066).
  '1009.3@-@tests/loop-selftest.sh@driver#theSuiteDoesNotInheritTheRunsRoots@the line that drops the run'"'"'s own roots before the first case, so the suite inherits the worktree a gate was started in and every case that types an absolute path is answered with a spelling relative to a root it never named (issue #1009)@s|^unset LOOP_WORKTREE LOOP_TOOL_RESULT_LEDGER LOOP_WORKTREE_SCRATCH_PATHS LOOP_STATE_FILE$|true|'
  # 1066.1 — the state root on the same line (issue #1066): the record takes `LOOP_STATE_FILE` off the drop and leaves
  # the three roots #1009 measured. The case's own arm starts a suite under the run's own state path, so the case it
  # starts is handed that path and fails naming it — the arm needs no environment the mutation harness must supply.
  '1066.1@-@tools/loop/tests/loop-selftest.sh@driver#theSuiteDoesNotInheritTheRunsRoots@the state file on the line that drops the run'"'"'s own roots before the first case, so a suite a case starts under the run'"'"'s record hands that record to its own case and a case that writes a state writes the live one (issue #1066)@s|^unset LOOP_WORKTREE LOOP_TOOL_RESULT_LEDGER LOOP_WORKTREE_SCRATCH_PATHS LOOP_STATE_FILE$|unset LOOP_WORKTREE LOOP_TOOL_RESULT_LEDGER LOOP_WORKTREE_SCRATCH_PATHS|'
  # 956.1 — a continuation the same ceiling ended is the item's shape (issue #956). The record puts the guards back in
  # charge of that reading, which is the tree this change was filed on: the item is blocked with `bound` beside it and
  # the next run re-enters it at full size — the reading the run of 2026-11-17T10:58Z paid 78.7 Mtok for over four items
  # (#917, #950, #894, #911) and closed none, each of them stopped at 142 576–143 943 against the recorded 143 124.
  '956.1@-@tools/loop/run.sh@run#aContinuationEndedOnTheSameCeilingStopsTooWide@the arm that records the shaping verdict when the continuation meets the same ceiling, so the item is handed to the next run at full size instead of being shaped (issue #956)@s|^  elif \[ "\$continuation_too_wide" -eq 1 \]; then$|  elif false; then|'
  # 1444.1 — the mode the child's report is opened with (issue #1444). Opened for writing at offset 0, the shell's
  # notice for the child the cap ended lands over the head of the child's own first line: measured 2026-12-17 on the
  # CI fork, the report held `Terminated` then `2-2.6, 3.x and 4.x do not fit one child's context bound` where the
  # child wrote `sections 2.2-2.6, …` — eleven bytes of the child's words gone, and the item's reason carried the
  # clipped line into the record a person reshapes the item from. The record puts the truncating open back.
  '1444.1@-@tools/loop/child.sh@run#aContinuationEndedOnTheSameCeilingStopsTooWide@the append mode the child'"'"'s report is opened with, so a notice written after the child'"'"'s own line lands beside it and never over its head@s|) >> "\$2" 2>&1 < /dev/null &|) > "\$2" 2>\&1 < /dev/null \&|'

  # 1044.x — the gate/evidence class is held at its own bound and keeps both ends (issue #1044). §4d attributes a red
  # run from the verdict line a gate log opens with and the failed step it closes on, so the class's cut is a head and
  # a tail — four times the recorded bound until #1044, twice it now. One record per half of that shape: the tail,
  # and the width the exemption holds rather than the absence of one.
  '1044.1@-@../pi-trim-result.mjs@adapter#theResultBoundExemptsGateEvidence@the tail the exempt class keeps, so a gate log arrives with its head alone and the failed step §4d closes on is withheld (issue #1044)@s|  const tail = gate ? bound - head : 0;|  const tail = 0;|'
  '1044.2@-@../pi-trim-result.mjs@adapter#theResultBoundExemptsGateEvidence@the width the class is held at, so the 5 000-character gate log arrives whole and nothing proves the exemption is a bound rather than an absence of one (issue #1044)@s|export const GATE_EVIDENCE_BOUND = 4000;|export const GATE_EVIDENCE_BOUND = 8000;|'
  # 1040.1 — the size verdict child A's arm writes when the worker's own turn bound ended the item with nothing merged
  # (issue #1040). Dropping the arm puts the bare unpick back, so the item keeps the eligibility that bought the same
  # 200 turns three times on #1021 and twice on #984, and the write the case reads never reaches the tracker: one hold,
  # the shaping label beside it and the in-progress mark off. Child A landed as #1039; this record is what makes the arm
  # falsifiable, which is the half the record case never covered.
  '1040.1@-@tools/loop/run.sh@run#aBoundCutItemAtTheWorkerTurnBoundIsHeldAsTooWide@the arm that holds a cut at the worker-role turn bound as `too-wide`, so the item is unpicked back to `agent/eligible` and the same bound is paid again on it (issue #1040)@s|^      elif \[ "\$stop_reason" = bound \] && \[ "\$bound_key" = LOOP_CHILD_TURNS_MAX_WORKER \]; then$|      elif false; then|'
  # 974.1/974.2 — the route a report names (issue #974, landed as #1081). A report said which rule it was worked
  # against in prose no step resolved, so a section number a document does not have was filed, reviewed and archived as
  # a route. The two records are the two halves of the resolution: one makes a § that does not exist resolve, one makes
  # the missing route line a refusal instead of the warning the first run reads.
  '974.1@-@tools/loop/lib.sh@check#aRouteSectionResolvesAgainstItsDocument@the comparison that resolves a cited § against the `## ` headings the document carries, so any id resolves and the id a document does not carry is filed as a route (issue #974)@s|^  grep -qxF "\$id" <<<"\$ids"$|  true|'
  '974.2@-@tools/loop/evidence-check.sh@check#aRouteSectionResolvesAgainstItsDocument@the arm that reads a missing route as the warning the run after the rule landed needs, so the first run of a tree whose reports predate the line refuses every one of them (issue #974)@s|^      if \[ "\$route_mode" = "fail" \]; then$|      if true; then|'
  # 1113.1 — the report's share of items whose route resolves (issue #1113). The resolution is `lib.sh`'s, so this
  # record mutates the function the gate's C6 and the report both call: 974.1 falsifies the comparison inside it for
  # the check's arm, and this one makes it answer true for every id, which is what the report must not read as a run
  # that routed every item.
  '1113.1@-@tools/loop/lib.sh@report#theRouteShareIsPrinted@the resolution the report counts, so every cited id resolves and a report no document carries is counted as routed (issue #1113)@s|^loop_route_resolves() {|loop_route_resolves() { return 0|'
  # 1027.1 — the report line that names a refused publish. Without it the refusal is a stderr event again and the
  # branch the remote does not carry is a fact only the events hold, which is the state the item was filed on.
  '1027.1@-@tools/loop/report.sh@worktree#aRejectedPushIsRecordedOnTheItem@the refused publish the report names, so the branch the remote does not carry is a fact no report line holds (issue #1027)@s|^printf .publish refused: %s.n. .*$|printf "publish refused: none"|'
  # 1035.1 — the state that names the verdict a blocked run carried. Without the arm `branch_state_of` answers the
  # verification the blocked attempt's own case log looked like, which is how an item its run had refused was adopted.
  '1035.1@-@tools/loop/worktree.sh@worktree#aBranchWhoseRunEndedBlockedIsNotAdoptable@the arm that answers gate-red for a branch whose run ended on a gate that did not pass, so the one case log a blocked attempt copied reads as the verification of its change and the item is adopted and closed (issue #1035)@s|^  \[ -z "\$gate_red" \] \|\| .*$|  : # the mutation drops the gate-red arm|'
  # 1108.1 / 1108.2 — the two regions a case-adding change must read, moved out of the cases file (issue #1108). The
  # move is only worth its lines if a second copy of either region is noticed where it would be paid for: a second arm
  # table put back at the cases file's top level returns the whole-suite read, and a missing layout row leaves the
  # index's bound declared by nobody. `driver#theCaseIndexIsItsOwnFile` is what must notice each.
  '1108.1@-@tools/loop/tests/loop-cases.sh@driver#theCaseIndexIsItsOwnFile@a second arm table put back at the cases file'"'"'s top level, so one case row is answered by reading the file that holds every body again (issue #1108)@s|^set -uo pipefail$|set -uo pipefail\nloop_gone() {\n  case "\$1" in\n    '"'"'state#initAndShowRoundTrips'"'"') fn=case_state_initAndShowRoundTrips\n  esac\n}|'
  '1108.2@-@tools/loop/layout.tsv@driver#theCaseIndexIsItsOwnFile@the row that bounds the index, so the file that is now the one path such a change edits is held to no number at all (issue #1108)@s|^tests/loop-case-index\.sh.*|# the mutation removes the row that bounds the index|'
  '1105.1@-@tools/loop/layout.tsv@driver#noEngineFileExceedsItsBound@the bound of a cases file lowered under its own length: the row is there and says nothing, which was the whole gap this bound closes (issue #1105)@s|^tests/cases/driver.sh[[:space:]][0-9]*[[:space:]]|tests/cases/driver.sh	1	|'
  '1144.1@-@tools/loop/run.sh@run#theRunsOwnResidueIsQuarantinedAndTheStartGoesOn@the pattern test that decides a path is the run own residue, so every start refuses on a scratch note again — the 58 rounds and 3.5 h the night of 2026-11-27 lost (issue #1144)@s|if loop_is_project_residue "\$residue_path"; then|if false; then|'
  '1145.1@-@tools/loop/tests/loop-selftest.sh@driver#aPoolWiderThanTheHostIsRefused@the refusal a pool wider than the host gets, so a caller number wider than the cores is taken and the suite thrashes as it did on 2026-12-01 when 25 run cases failed at --jobs 8 and all passed at 4 (issue #1145)@s|if \[ "\$typed" -gt "\$n" \]; then|if [ "\$typed" -gt 99999 ]; then|'
  '1132.1@-@tools/loop/core/Bounds.java@core#theRoleBoundIsOneAnswer@whether the recorded key fired inverted, so a role whose key the profile records is reported as reading the fallback and the run header can no longer say which bound it applied (issue #1132)@s|value == null ? fallback : value, value != null);|value == null ? fallback : value, value == null);|'
  '1120.1@-@tools/loop/core/Budget.java@core#theBudgetDecisionIsOneObject@the spread the floor is derived with widened, so a run that can pay for the next item is refused it (issues #908, #1120)@s|minutes \* 1\.5|minutes * 2.5|'
  '1133.1@-@tools/loop/core/AgentCommand.java@core#theAgentCommandChainIsOneAnswer@the role candidate built from the role head, so a hyphenated role reads the head key where its own belongs and the order no longer keeps the role key above the head class key (issue #1133)@s|String roleKey = prefix + "_" + spelled(role);|String roleKey = prefix + "_" + spelled(head(role));|'
  '1148.1@-@tools/loop/lib.sh@run#theRunsOwnResidueIsQuarantinedAndTheStartGoesOn@the dot clause that makes a root dot-note residue by its shape, so a scratch name no pattern list carries refuses the next start again — the shape that cost 3.5 h on the night of 2026-11-27 (issue #1148)@s|^    \.\*) return 0|    .*) return 1|'
  '977.1@-@tools/loop/lib.sh@run#aDivergentRouteIsPrintedBesideTheVerdict@the line the comparison leaves, deleted, so two sets that differ record nothing and the report prints no divergence — the silence the item was filed against (issue #977)@s|^  printf .worker %s · reviewer %s.*$|  : # mutated|'
  '985.1@-@tools/loop/loop.conf@run#eachRoleIsBoundedByItsOwnContext@the pre-gate context key deleted from the profile, so the round before the gate silently narrows back to the number the item records (issue #985)@s|^LOOP_ITEM_CONTEXT_MAX_REVIEWER_PRE_GATE=.*$||'
  '952.1@-@tools/loop/core/Report.java@core#theReportShapeIsOneAnswer@the newline test that says an answer arrived whole dropped, so a report cut mid-word reads as an answer and the run acts on it (issues #224, #952)@s#if (bytes > 0 \&\& text.endsWith("\\n")) {#if (bytes > 0) {#'
  '1135.2@-@tools/loop/worktree.sh@prescreen#anAheadBranchIsWorkNotAQuestion@the shape test that separates a divergent branch from a fast-forward, so a branch a replay could conflict with is adopted rather than asked about (issue #1135)@s#\[ "$behind" -gt 0 \]#[ "$behind" -gt 99 ]#'
  # 1065.1 — the split that says a closure was adopted (issue #1065). The state records the fact (#1064) and
  # report.sh prints the adopted count the core derived; zeroing it in the projection leaves every adopted closure
  # counted as an authored one, which is the reading the item was filed against — `closed 4` over a run whose two
  # closures were adoptions, and a row saying `done` where the run spent nothing.
  '1065.1@-@tools/loop/report.sh@report#anAdoptedClosureSaysSo@the figure the yield line splits out of its closures, so a run that spent nothing on half of them prints the same shape as one that spent on all of them (issue #1065)@s|\.closed, \.adopted, \.misdiagnosed|.closed, 0, .misdiagnosed|'
  # 1065.2 and 1065.3 — the state's own two readers of the same fact (issue #1065): the count its `show` and its run
  # report print beside `cut N`, and the outcome column that says `adopted`. Each is read from the recorded field, so
  # dropping either leaves an adoption reaching the reader as an authored closure the run spent nothing on.
  '1065.2@-@tools/loop/state-readers.sh@report#anAdoptedClosureSaysSo@the split the live show and the run report count beside cut N, so an adoption is counted as an authored closure and the run shape reads as if it had spent on it (issue #1065)@s|· of which adopted|· adopted|'
  # 1077.1 — the price the yield line carries beside its counts (issue #1077). Dropping the clause leaves the line
  # counting how a run's items ended and saying nothing about what they cost, which is the state the item was filed
  # against; the case that reads the price fails on the missing clause.
  '1077.1@-@tools/loop/report.sh@report#theYieldLinePricesALanding@the price of a landing the yield line carries, so a finished run prints what it landed and nothing about what the landings cost (issue #1077)@s|· tokens per landed item %s ·|· |'
  '1065.3@-@tools/loop/state-readers.sh@report#anAdoptedClosureSaysSo@the outcome column that says an adopted closure is one, so the row says a spent closure where the run spent nothing (issue #1065)@s|then "adopted" else|then .result else|'
  # 1140.1 — the arm that reads a bound-ended review round on a green gate as the item's delivery. Without it the
  # round the run's own bound ended is recorded `cut` and the item stays open although its gate passed and its branch
  # is ready to land — the shape three items of one afternoon were landed and closed by hand from (#1137, #1131, #1129).
  '1160.1@-@tools/loop/run.sh@run#aBoundEndedChildOnItsOwnDeliveryIsNotACut@the arm that reads a bound-ended kept tree as the delivery is never taken, so a round that ended at a bound with its change archived and its gate passed is recorded cut and landed by hand (issue #1160)@s|if \[ "\${cut_delivery:-0}" -eq 1 \]; then|if false; then|'
  # 1597.1 — the arm a bound-ended child’s own commits deliver (issue #1597). The shape the run’s own bound creates most
  # often is a child ended at that bound with its change committed and the kept work passing the gate; without this arm
  # it is recorded cut, and a cut keeps the branch **and** the item — the backlog’s biggest outflow, 18 of 41 items.
  '1597.1@-@tools/loop/run.sh@run#aBoundEndedChildWithCommitsEndsDone@the arm that reads a passed gate on the patch a cut keeps as the delivery is read as one that requires a failure, so a child the bound ended on work the gate passed is recorded cut with its branch and its item kept (issue #1597)@s|^        \[ "\${cut_gate_result:-}" = passed \]; then$|        [ "${cut_gate_result:-}" = failed ]; then|'

  # 1064.x — the adoption fact #1064 wrote, given its falsification (issue #1068). The requirement is three sites and
  # its case reads all three, so one record would leave two of them revertible: the key a new record is built with,
  # the join arm a second account travels through, and the flag the one writer both adoption paths go through passes.
  # The ids are that requirement's number rather than this item's because the records falsify issue #1064's hunks and
  # add no rule of their own; `state#anAdoptedClosureIsRecordedAsOne` is the case each of them must move.
  '1064.1@-@tools/loop/state-item.sh@state#anAdoptedClosureIsRecordedAsOne@the key a new record is built with, so an adopted closure reaches the record as no fact at all and the case reads it as one the run worked (issue #1068)@s|^                  adopted:(if \$adopted == "" then null else true end),$|                  adopted:null,|'
  '1064.2@-@tools/loop/state-item.sh@state#anAdoptedClosureIsRecordedAsOne@the join arm a second account travels through, so the adoption a record holds is lost the moment the item is recorded again (issue #1068)@s#^          | \.adopted = (if \$adopted == "" then \.adopted else true end)$#          | .adopted = .adopted#'
  '1064.3@-@tools/loop/leftovers.sh@state#anAdoptedClosureIsRecordedAsOne@the flag the one writer both adoption paths go through passes, so a landed branch is recorded as a closure the run worked (issue #1068)@s|--merged-sha "\$base" --adopted yes|--merged-sha "\$base"|'
  # 1183.x — the phase table's three structural cases, one record each. The table is a declaration the suite reads in
  # both directions, so a row is what a case owns: the count and the owner (`everyEngineScriptIsInTheTable`), the body
  # behind the owner (`anOwnedFunctionIsInItsOwnersFile`) and the position the row stands at (`theSourceOrderIsDeclared`).
  # One record per case, because a record that moved two of them would leave one of the three revertible.
  '1183.1@-@tools/loop/phases.tsv@driver#everyEngineScriptIsInTheTable@the last row, so the table describes ten of the eleven phase lines and the row count is what refuses it (issue #1183)@s|^commit\tworktree.sh\tworktree base gate\tcommit branch\tcommit\t11\trunning$||'
  '1183.2@-@tools/loop/phases.tsv@driver#anOwnedFunctionIsInItsOwnersFile@the worktree row handed to a script that holds no function, so a phase names a file with no body behind it (issue #1183)@s|^worktree\tworktree-arm.sh\t|worktree\tlabels.sh\t|'
  '1183.3@-@tools/loop/phases.tsv@driver#theSourceOrderIsDeclared@the gate row carrying an order it does not stand at, so position 10 is declared twice and nothing declares the eleventh site (issue #1183)@s|^gate\tgate-arm.sh\tgate-tally gate_xmls\tgate_xmls\tgate\t10\twaiting$|gate\tgate.sh\tgate-tally gate_xmls\tgate_xmls\tgate\t9\twaiting|'
  # 1184.x — the pre-screen arm's own verdict, given its falsification. The arm's three exits are one `case`: `0` is
  # the ordinary way on, `3` is "nothing eligible" (a stopped clock, not a failure) and anything else is the refusal
  # that records why. `prescreen#thePreScreenArmEndsTheRunWhenNothingIsEligible` enters the run at that arm and reads
  # the `3` arm's own end, so the label it stands on is the line the record moves.
  '1184.1@-@tools/loop/prescreen-arm.sh@prescreen#thePreScreenArmEndsTheRunWhenNothingIsEligible@the `3` arm of the verdict renamed, so a pre-screen that found no candidate falls into the refusal arm and ends a stopped clock as a failure (issue #1184)@s|^    3)$|    9)|'
  # 1226.x — the item arm's one body, given its falsification (issue #1226). The row at order 4 names `child.sh`, and
  # the name that file defines is what the case reads first: a function renamed there leaves the row naming a body its
  # owner no longer holds, which is the defect #1183 wrote the row to catch.
  '1226.1@-@tools/loop/child.sh@run#theWorkerArmIsTheChildsOwnBody@the name the item arm row is read against, so the row names a body the file no longer defines (issue #1226)@s|^worker_phase|worker_patch|'
  # 1227.x — the continuation arm's own bodies, given their falsification (issue #1227). The row at order 5 names
  # `child.sh` and the case reads both names that file defines, so a body renamed there leaves the row naming a step
  # its owner no longer holds — the defect #1183 wrote the row to catch, on the arm the bound's end enters.
  '1227.1@-@tools/loop/child.sh@run#theContinuationArmIsTheChildsOwnBody@the name the continuation row is read against, so the row names a body the file no longer defines (issue #1227)@s|^continuation_prep|continuation_prepare|'
  # 1237.x — the arm that ends on a round which answered nothing, given its falsification (issue #1237, the owner's
  # decision A of 2026-12-06T13:23:03Z). The round's work is written to the item's patch and the working copy is then
  # cleared, so the retried start meets a clean tree and a stop leaves the next start one; the mutation drops the
  # discard, which leaves exactly the dirt the six staged paths of 2026-12-06 refused every round with.
  '1237.1@-@tools/loop/run.sh@run#aRoundThatAnsweredNothingTwiceLeavesACleanTree@the discard that clears the work a round answered nothing over, so no later start is refused for the run-s own dirt@s|^      if ! discard_kept_worktree answer-empty-discard|      if false \&\& ! discard_kept_worktree answer-empty-discard|'
  '1264.1@-@tools/loop/run.sh@run#aRefusedEndItemCommitIsNamedByTheRun@the status read of the run-s own commit, so a commit a project-s hook refused is named and its tree read as uncommitted@s#^    end_item_out=\$(loop_worktree end-item "\$issue" "\$slug" 2>&1) || end_item_status=\$?$#    loop_worktree end-item "$issue" "$slug" >/dev/null 2>\&1 || true#'
  '1228.1@-@tools/loop/child.sh@run#theEmptyAnswerArmIsTheChildsOwnBody@the name the retry row is read against, so the row names a phase the file no longer defines (issue #1228)@s|^empty_answer_phase|empty_answer_stage|'
  '1229.1@-@tools/loop/run.sh@run#thePreGateRoundAndTheCorrectiveRoundAreTheChildsOwnBodies@the entry entering the round before the gate, so the arm the case says is entered once is entered nowhere@s|^    pre_gate_round$|    :|'
  '1236.1@-@tools/loop/gate.sh@gate#aBaseThatMovedDuringTheGateIsStillMeasured@the detached worktree that stands at a base no tree stands at, so the measurement is skipped and the base red stays with the item@s|^  git -C "\$LOOP_ROOT" worktree add --detach "\$tmp" "\$base" >/dev/null 2>&1 \|\| return 1$|  return 1|'
  '1286.1@-@tools/loop/run.sh@driver#theDeliveryArmIsItsOwnersBody@the entry entering the delivery arm, so the commit a bound-ended child delivery needs is entered nowhere@s|^        delivery_commit "\$issue" "\$slug"$|        :|'
  '1287.1@-@tools/loop/run.sh@driver#theEvidenceReadingIsItsOwnersBody@the entry entering the evidence reading, so nothing says what the item cited or what its archived change carried, and the closure reads an empty reading@s|^  evidence_reading "|  : "|'
  '1285.1@-@tools/loop/run.sh@driver#theGateFieldIsItsOwnersBody@the entry composing the gate field, so the record carries an empty gate for every item and the tally the item gate wrote is read nowhere@s|^  gate_field_of "|  : "|'
  '1188.1@-@tools/loop/run.sh@driver#theRedTallyRefusalIsTheGateArmsBody@the entry entering the red-tally refusal, so an item closes on a gate that did not pass and no waiver is ever read@s|^  gate_red_refusal "|  : "|'
  '1292.1@-@tools/loop/run.sh@driver#theReviewRoundsChildIsItsOwnersBody@the entry entering the round child, so a review round is announced and started nowhere and the item is decided from no reviewer at all@s|^      review_round_child$|      :|'
  '1295.1@-@tools/loop/phases.tsv@driver#theReviewPhaseHasARowAndASite@the owner the review row names, so the phase work is the entry own and no arm holds it@s|^review\treview-arm.sh\t|review\trun.sh\t|'
  '1296.1@-@tools/loop/run.sh@driver#theReviewWriteGuardsAreTheArmsBody@the entry entering the write guards, so a round the reviewer wrote through is never discarded and its answer is read as the reviewer answer@s|^      review_write_guards$|      :|'
  '1297.1@-@tools/loop/run.sh@driver#theReviewBoundArmsAndTheGreenCutAreTheArmsBody@the entry entering the bound arms, so a round a bound ended is not read as one and its verdict is decided by the code after the loop@s|^      review_bound_arms$|      :|'
  '1294.1@-@tools/loop/run.sh@driver#theReviewVerdictIsTheArmsBody@the entry entering the verdict reading, so a round answer is never read and the item goes on to the rework on a report nobody graded@s|^      review_verdict_of$|      :|'
  '1190.1@-@tools/loop/run.sh@driver#theRoundsARefusalEarnsAreTheArmsBody@the entry entering the extra-round decision, so a refusal that earns a corrective round never gets it and the item stops a round early@s|^      review_extra_rounds$|      :|'
  '1299.1@-@tools/loop/run.sh@driver#theCloseMergeIsTheArmsBody@the entry entering the merge, so a closed item is closed on a branch nobody merged into the base@s|^    close_merge "|    : "|'
  '1300.1@-@tools/loop/run.sh@driver#theClosureIsTheArmsBody@the entry entering the closure, so a closed item leaves no evidence list, no reason and no state write behind it@s|^      close_write_closure$|      :|'
  '1349.1@-@tools/loop/close-arm.sh@run#theForgeMergesTheVerifiedPullRequest@the close arm asking the forge to land, so a request the run opened is never merged and the record says the local landing stands for an item the forge would have taken@s|^  forge_merge_landing "\$issue" "\$number" "\$branch"$|  :|'
  '1192.1@-@tools/loop/run.sh@driver#theRunsReportIsTheArmsBody@the entry entering the run own record, so a run that ends prints no report and leaves its worktree and branches behind@s|^  run_report_arm$|  :|'
  '1346.1@-@tools/loop/worktree.sh@worktree#anInterruptedCommitIsNamedAsTheRunsOwn@the trailer the state reads, so a tree that holds the whole change is named the same as one that holds nothing@s#^  if \[ -z "\$change" \] && gitr log -1 .*$#  if false; then#'
  '1345.1@-@tools/loop/run.sh@run#aChildTheRunEndedLeavesItsTreeCommitted@the call that commits the tree the run ended a child on, so the work is a patch and a tree nobody committed again@s|commit-interrupted "\$issue" "\$slug"|branch-state "$issue" "$slug"|'
  '1311.1@-@tools/loop/prescreen.sh@prescreen#anItemOverTheReadsWindowIsRefused@the comparison of the figure against the window, so an item past it is worked and the window is a number nothing reads@s|^        if \[ "\$reads_max" -gt 0 \] && \[ "\$reads" -gt "\$reads_max" \]; then$|        if :; then|'
  '1344.1@-@tools/loop/core/Tick.java@run#aPersonMovedItemIsWorkedBeforeTheQueueHead@the head the set picks, so a moved item is counted as ready and then ignored by the answer@s|^        Map<String, Object> pick = movedFirst == null ? first : movedFirst;$|        Map<String, Object> pick = first;|'
  '1343.1@-@tools/loop/poll.sh@poll#aMovedItemIsNamedAndASteadyOneIsNot@the comparison of the stamp, so an edited item reads as steady and a move late in the night is never named@s,^       elif \$was.updatedAt != \$e.value.updatedAt then "edited"$,       elif false then "edited",'
  '1177.1@-@tools/loop/worktree.sh@worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished@the rebase itself, so a branch behind the base is reported as rebased and left exactly where it was@s,^  if ! gitw rebase "\$base" [^\n]*$,  if ! :; then  #,'
  '1482.1@-@tools/loop/worktree.sh@run#aRebaseMarksTheGateEvidenceStale@the stale evidence record the rebase writes, so the old green verdict is read as adoption after the commits are rewritten@s|^  mark_rebased_evidence_stale "\$issue" "\$branch" "\$base"$|  :|'
  '1497.1@-@tools/loop/leftovers.sh@run#aConflictingStandingRequestIsRebasedAtTheBoundary@the boundary offer to the rebase, so a conflicting standing request is never repaired before the ceiling is read@s|^    rebase_onto_base "\$issue" "\$branch" "\$base" \|\| true$|    :|'
  '1240.1@-@tools/loop/run.sh@run#aForkCarriesTheRecommendationItsChildMade@the line that carries the fork recommendation onto the tracker, so an answered fork has nothing to compare with@s,^        \[ -z "\$worker_recommends" \].*$,        :,'
  '1240.2@-@tools/loop/evidence.sh@run#aReportNamingNoOutcomeWritesNoMarker@the guard that makes a fifth value write no marker, so any word a child writes becomes a recommendation@s,^    continue|device|park|retire) printf,    *) printf,'
  '1182.1@-@tools/loop/lib.sh@run#theItemsStateIsOneCommentEditedInPlace@the id the first answer carried is recorded, so every later transition edits that comment instead of posting another@s,^  bash "\$LOOP_DIR/state.sh" roll-comment "\$item_no" --id "\$id".*$,  :,'
  '883.4@-@tools/loop/leftovers.sh@run#aRefusedLandingIsRecordedWithItsBranchAndPaths@the branch the refusal asked to land is recorded, so the report can name which work the base would not take@s,^    merge_refused_branch="\$branch"$,    :,'
  '1168.1@-@tools/loop/state-item.sh@state#twoItemsKeepTheirOwnStepAndLock@the entry an item gets is keyed by its issue, so the start of a second item adds a row instead of overwriting the first@s,^    | .live = ((.live // ..) | map(select(.issue != .*$,    | .live = [.current],'
  '1224.1@-@../pi-child-events.sh@adapter#theChildIsHandedItsPromptText@the form that makes the agent include the prompt text, so the child gets a bare path and spends its first read on its own instructions@s,^prompt_arg="@,prompt_arg=",'
  '1308.1@-@tools/loop/evidence.sh@run#childOutlastingTheWallClockIsCut@the arm that names the clock as the bound the child was ended at, so the item records a cut nobody can attribute@s,^        \[ -z "\$value" \] \|\| key=LOOP_CHILD_MAX_SECONDS$,        :,'
  '1309.1@-@tools/loop/child.sh@run#anEmptyAnswerOverACommitIsTheChangePhasesFailure@the post-mortem a silent child leaves, so its cut can be read afterwards at all@s,^  if \[ "\$worker_exit" -eq 0 \] && \[ ! -s "\${worker_report:-/dev/null}" \]; then$,  if false; then,'
  '1310.1@-@tools/loop/child.sh@prompt#aCutInputSaysWhichPartsTheRoundRead@the reader that puts what the round read into the item record, so a round that graded the head alone leaves the same record as one that read everything@s,pre_gate_read=\$,pre_gate_read=,'
  '1315.1@-@tools/loop/evidence.sh@step#theInputRecordCarriesWhatTheArmsRead@the filling of the record itself, so an arm reads null instead of the value the entry holds@s|^step_input_read() .*$|step_input_read() { return 0;|'
  '1319.1@-@tools/loop/evidence.sh@block#unverifiedAndChildFailedAreFunctionsOfTheRecord@the class function that answers a child that exited non-zero, so the reason the arm writes has no second home@s|^class_unverified() .*$|class_unverified() { return 2;|'
  '1318.1@-@tools/loop/evidence.sh@step#uncommittedAndRefusedAreFunctionsOfTheRecord@the class function that answers the refused commit, so the reason the arm writes has no second home@s|^class_uncommitted() .*$|class_uncommitted() { return 2;|'
  '1320.1@-@tools/loop/evidence.sh@block#theSingleSiteClassesAreFunctionsOfTheRecord@the class function that answers the merge the base refused, so the reason that site writes has no second home@s|^class_unmergeable() .*$|class_unmergeable() { return 2;|'
  '1320.2@-@tools/loop/evidence.sh@block#theSingleSiteClassesAreFunctionsOfTheRecord@the class function that answers a report the transport cut short twice, so a cut round would return no verdict at all@s|^class_unanswered() .*$|class_unanswered() { return 2;|'
  '1320.3@-@tools/loop/evidence.sh@block#theSingleSiteClassesAreFunctionsOfTheRecord@the class function that answers a round the reviewer wrote through, so that sentence exists only at the arm@s|^class_reviewer_wrote() .*$|class_reviewer_wrote() { return 2;|'
  '1320.4@-@tools/loop/evidence.sh@block#theSingleSiteClassesAreFunctionsOfTheRecord@the class function that answers a falsification the moved tree contradicts, so the item reads as mis-diagnosed@s|^class_contradicted() .*$|class_contradicted() { return 2;|'
  '1320.5@-@tools/loop/evidence.sh@block#theSingleSiteClassesAreFunctionsOfTheRecord@the class function that answers the blocked verdict, so the root cause and gate claim the record carries are lost@s|^class_child_blocked() .*$|class_child_blocked() { return 2;|'
  '1290.1@-@tools/loop/gate.sh@gate#aBaseRedMeasurementIsNotPaidTwice@the note a gate reads before it measures, so a step this run already paid for is measured a second time and the whole suite is paid twice@s|^  if \[ "\$(loop_state get run.baseRedTried|  if false \&\& [ "$(loop_state get run.baseRedTried|'
  '1290.2@-@tools/loop/gate.sh@gate#aBaseRedMeasurementIsNotPaidTwice@the note written before the child starts, so a measurement that overruns leaves nothing behind and the next round pays it again@s|^  loop_state base-red-attempt --step "\$cmd" --base "\$base" >/dev/null 2>&1 \|\| true$|  :|'
  '1299.2@-@tools/loop/close-arm.sh@run#aMergedBranchIsRemoved@the release of the branch the merge consumed, so the branch the run merged is still standing when its report is printed and only the end sweep answers for it@s#^  bash "\$LOOP_DIR/worktree.sh" release-branch "\$branch" >&2 \|\| true$#  :#'
  '1190.2@-@tools/loop/review-arm.sh@run#aCorrectiveRefusalEarnsOneMoreRound@the corrective round the entry is promised, so a refusal that names only deletions stops at the cap instead of buying the round@s|^      corrective_round_used=1$|      :|'
  '1297.2@-@tools/loop/review-arm.sh@run#aGreenCutIsTheItemsDelivery@the condition the green cut stands on, so a round a bound ended over a tree the gate passed is cut instead of delivered@s|^      if \[ "\$(gate_tally_state "\$gate_field")" = green \] &&|      if false \&\&|'
  '1295.2@-@tools/loop/run.sh@driver#theReviewPhaseHasARowAndASite@the site the review row names, so the table describes a phase the entry never prints@s|^    progress review "|    : "|'
  '1194.1@-@tools/loop/tests/loop-selftest.sh@driver#aScratchRootACaseMadeReadOnlyIsStillRemoved@the write bit the teardown restores before it removes the scratch root it made, so a tree a case made read-only is left standing and nothing of that root is removed@s#^  chmod -R u+w "\$tmp" 2>/dev/null \|\| true$#  :#'
  '1236.2@-@tools/loop/gate.sh@gate#aBaseThatMovedDuringTheGateIsStillMeasured@the release of the tree the measurement stood in, so every measurement leaves a detached worktree in the run state directory@s#^  \[ -n "\${base_tree_temp:-}" \] \|\| return 0$#  [ -z "${base_tree_temp:-}" ] || return 0#'
  '1230.1@-@tools/loop/child.sh@run#thePreGateRoundAndTheCorrectiveRoundAreTheChildsOwnBodies@the row naming a phase the file no longer defines, so the corrective round the entry calls is a name nothing assigns@s|^corrective_round\(\)|corrective_pass()|'
  # 1316.1 — each block class is one function of the step's record (issue #1316, #1169's second child). Without the
  # wording that tells the round-2 tail worker's reason from the round-2 worker's, two sites return one reason and the
  # class no longer says which of them stopped the item.
  '1316.1@-@tools/loop/core/Classify.java@block#outsideWriteIsOneFunctionOfTheRecord@the wording that separates the tail worker reason from the round-2 worker one, so two sites return one reason@s|the round-2 tail worker wrote outside the worktree|the round-2 worker wrote outside the worktree|'
  # 1317.1 — one classifier answers every block site (issue #1317, #1169's third and last child). Without the write, a
  # site's verdict is whatever the globals held before the call, so an item blocked through the classifier records
  # nothing and the reason a person reads is missing.
  '1317.1@-@tools/loop/evidence.sh@block#theClassifierWritesTheVerdictItsClassReturns@the write of the verdict the class returned, so a site blocks with the globals it was handed@s|^  block "\${verdict|  : "\${verdict|'
  # 1317.2 — the table is read against the calls, so a site turned back into its own write is a row with no site: the
  # classifier's promise, that no arm builds a block reason of its own, is the one the table holds.
  '1317.2@-@tools/loop/run.sh@block#theClassifierAnswersEverySiteThatBlocks@the last site that commits nothing, turned back into its own write, so the table names a site no engine file calls@s|^    step_classify uncommitted no-archived-change$|    block uncommitted x|'
  '1391.1@-@tools/loop/gate.sh@gate#aStepsUnnamedRedIsPairedByItsLine@the comparison of the two unnamed lines, so any unnamed red the record holds at the step is waived@s|^          if \[ -n "\$now_line" \] && \[ "\$now_line" = "\$base_line" \]; then$|          if true; then|'
  # 1141.1 and 1141.2 are the kept patch's own two arms (issue #1141): #1127 added them to
  # `run#childWriteOutsideTheWorktreeIsNoted` and proved them with a record that reddened `:801`, an assertion the case
  # already carried, so neither arm was falsified by anything. 1141.1 removes the walk that copies the round's untracked
  # path into the patch, and the case must redden at the assertion that the patch carries `+++ b/demo-owned.txt`;
  # 1141.2 hands the arm the tree the run left instead of the tree it started on, which is the distinction #1127's
  # arm exists for: the copy of `HEAD` is replaced by a copy of `$p` and the case must redden at the `git apply
  # --check` line, while the `+++ b/<path>` arm beside it still holds.
  '1141.1@-@tools/loop/leftovers.sh@run#childWriteOutsideTheWorktreeIsNoted@the walk that copies an untracked path the round wrote into the kept patch, so the patch carries a +++ b/ hunk of it (issue #1141)@s|^      diff -u --label /dev/null --label "b/\$p" /dev/null "\$LOOP_ROOT/\$p" >> "\$path" 2>/dev/null \|\| true$|      : # the mutation copies no untracked path into the patch|'
  '1141.2@-@tools/loop/tests/cases/run-3.sh@run#childWriteOutsideTheWorktreeIsNoted@the tree the kept patch is checked against, so the arm that applies it to the tree the run started on applies it to the tree the run left (issue #1141)@s%^  git -C "\$p" archive HEAD \| tar -x -C "\$start_tree" \|\| fail "could not take the tree the run started on"$%  cp -a "$p/." "$start_tree/" 2>/dev/null || fail "could not take the tree the run started on"%'
  # 948.1 — a step that is stopped rather than slow is named while it is stopped (issue #948): without the look at the
  # group's state the wave prints nothing for that step until its bound, and the bound then reports the step as an
  # overrun — a fact that no case backs.
  '948.1@-@tools/loop/gate.sh@gate#aStoppedStepIsNamedBeforeItsBound@the look that names a step whose group holds a stopped process, before its bound ends it (issue #948)@s|^        proc_group_stopped "\${st_pid\[slot\]}"$|        : # the mutation never looks at the group|'
  # 1433.1 — the worker's self-grading block names the deterministic checks the gate's own scope map selects
  # (issue #1433): without the rule-routes check named, the case must notice the missing structural pass.
  '1433.1@-@tools/loop/prompts/worker.md@prompt#workerGradesItsOwnDiffBeforeItReports@the named rule-routes check in the deterministic self-check pass (issue #1433)@s|tools/check-rule-routes\.sh|tools/check-route-rules.sh|'
  # 1402.1 — the lock is per slot, not per repository (issue #1402). Without the write, slot 2's lock is slot 1's,
  # so a run waiting on its gate is a repository that does nothing and the case that holds the change is the only
  # thing that notices; the refusal a person relies on — a second run in the same slot — stays green either way.
  '1402.1@-@tools/loop/state-common.sh@state#aSecondSlotsRunIsNotRefusedByTheFirstsLock@the lock that keeps one run per slot@s|^  \[ "\${LOOP_SLOT:-1}" -eq 1 \] \|\| LOCK_FILE="\$LOCK_FILE-\$LOOP_SLOT"$|  : # the mutation keeps one lock per repository|'
  # 1472.1 — a boundary whose pre-screen cannot be read records the failure and stops the run (issue #1472):
  # without the record the guard case reads `queue empty` as a taken reading and an outage is indistinguishable
  # from an empty queue.
  '1472.1@-@tools/loop/prescreen-arm.sh@run#aBoundaryWithoutAReadingKeepsItsQueue@the record that the boundary pre-screen could not be read (issue #1472)@s|^  loop_state prescreen-failed "\$prescreen_status" >/dev/null 2>&1 \|\| true$|  : # the mutation drops the failure record|'
  # 1493.1 — the item boundary records a request that still reads CONFLICTING (issue #1493): without the call the
  # request is never written to the run's record and the guard finds no `pr-conflicted` event for #42.
  '1493.1@-@tools/loop/run.sh@run#aConflictedRequestAtTheBoundaryIsRecorded@the boundary records a request that still reads CONFLICTING (issue #1493)@s|^      boundary_record_conflicted_requests$|      : # the mutation drops the boundary conflict record|'
  # 1485.1 — a waiting request keeps the item's in-progress mark and is offered to the boundary, not worked again
  # (issue #1485): without the record read the pre-screen hands the item to a child again.
  '1485.1@-@tools/loop/prescreen.sh@land#aRequestOpenItemIsNotWorkedAgain@the record that the pre-screen offers the waiting request instead of queueing the item (issue #1485)@s|^    verdict="request-open"$|    verdict="eligible"|'
  # 1488.1 — a start copies the pre-screen boundary that offered its item onto the current item and its live entry
  # (issue #1488): without the copy the show cannot name which reading offered the item after a later queue pass.
  '1488.1@-@tools/loop/state-item.sh@run#theStartNamesTheBoundaryThatOfferedIt@the start copies the pre-screen boundary onto the current item and its live entry (issue #1488)@s|boundary:\$boundary|boundary:null|'
  # 1464.1 — a landing commit the base's remote-tracking branch does not carry is named unpublished instead of
  # counted as landed (issue #1464): without the comparison the report keeps counting it as a landing.
  '1464.1@-@tools/loop/report.sh@land#anUnpublishedLandingIsNamed@the comparison of a landing commit with the base remote-tracking branch, so a landing origin/main never received is counted as landed (issue #1464)@s|^    if ! git -C "\$LOOP_ROOT" merge-base --is-ancestor .* then$|    if false; then|'
  # 1464.2 — the ancestry test's direction, so a landing origin/main carries is named unpublished instead of counted
  # (issue #1464).
  '1464.2@-@tools/loop/report.sh@land#aPublishedLandingIsCounted@the ancestry test direction, so a landing origin/main carries is named unpublished instead of counted (issue #1464)@s|^    if ! git -C "$LOOP_ROOT" merge-base --is-ancestor |    if git -C "$LOOP_ROOT" merge-base --is-ancestor |'
  # 1455.1 — the run removes the item's source copy in the project tree once the first commit carries the change
  # (issue #1455): without the removal the second, divergent copy stands in the project tree after the commit.
  '1455.1@-@tools/loop/worktree.sh@run#aCreatedChangeIsCommittedWithTheItem@the source copy is removed after the first commit carries it (issue #1455)@s|^    rm -rf -- "\$LOOP_ROOT/\$source" \|\|$|    : "\$LOOP_ROOT/\$source" \|\||'
  # 1494.1 — a conflicting request is not counted against the in-flight ceiling (issue #1494): restoring the unfiltered
  # count makes the guard case stop at the ceiling of three instead of starting item 21.
  # 1516.1 — the bounded retry of the open pull requests read before a remote ref is kept (issue #1516): without the
  # retry the first failed read keeps every remote ref, and the case must notice.
  '1516.1@-@tools/loop/lib.sh@worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept@the bounded retry of the open pull requests read before a remote ref is kept (issue #1516)@s|^    \[ "\$attempt" -le "\$max" \] \|\| return 1$|    return 1|'
  # 1516.2 — an unreadable open-pull-request read keeps every remote ref and names the count (issue #1516): dropping
  # the unread mark lets the sweep delete a ref nobody could judge.
  '1516.2@-@tools/loop/worktree.sh@worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept@the unreadable open-pull-request read keeping every remote ref and naming the count (issue #1516)@s%pr_unread=1$%pr_unread=0%'
  # 1495.1 — the restore reads its paths from the project tree's own readings, not from the round's kept patch
  # (issue #1495): with the patch deciding again, the case reads ops.txt named back in place of round-wrote.txt.
  '1495.1@-@tools/loop/leftovers.sh@run#theRestoreReadsTheProjectTreeNotThePatch@the restore reading its paths from the project tree instead of the round'"'"'s kept patch (issue #1495)@s|^  paths=\$(printf .*loop_drop_ignorable_writes .*$|  paths=\$(sed -n '"'"'s#^diff --git a/.* b/##p'"'"' "$4")|'
  # 1496.3 — a gitignored path the round did not write stands (issue #1496): without the `git check-ignore` guard
  # the untracked arm's `clean`/`rm` pair deletes the operator's path, and the case's standing-file assertion reddens.
  '1496.3@-@tools/loop/leftovers.sh@run#anIgnoredPathTheRoundDidNotWriteStands@the guard leaving a gitignored path the round did not write standing, so the restore deletes the operator own path (issue #1496)@s|^      if git -C "\$LOOP_ROOT" check-ignore -q -- "\$p" >/dev/null 2>&1; then$|      if false; then|'
  # 1463.1 — a base branch ahead of its remote's base branch is refused before the pre-screen (issue #1463): without
  # the reading the run works the items on a base the next reset drops, while the tracker still says the work landed.
  '1463.1@-@tools/loop/run.sh@run#theBaseAheadOfItsRemoteIsRefused@the refusal of a base carrying commits the remote base branch lacks (issue #1463)@s|^if \[ "\$ahead_count" -gt 0 \]; then$|if false; then|'
  # 1666.1 — the rebase pass sets aside a request whose branch the base already contains (issue #1666):
  # without the containment read the same settled branch is rebased at every boundary, which the case that
  # says a settled request is not rebased measures.
  # 1660.1 — the device branch asks the profile's probe before it refuses (issue #1660): a branch that
  # refuses without asking spends no child on an item the host's device could have proved.
  '1660.1@-@tools/loop/prescreen.sh@prescreen#aDeviceTheProjectAnswersIsWork@the device branch refuses every device item, so a branch that refuses even when the probe answered must fail the case that says an answered device is work (issue #1660)@s|^  elif \[ "\$status" = "\$device_status" \] && \[ -n "\$device_status" \] && \[ "\$device_allowed" -eq 0 \]; then$|  elif [ "$status" = "$device_status" ]; then|'
  # 1748.1 — the device branch compares the surface the probe reported against the categories the profile ties to a
  # surface (issue #1748): a branch that offers on presence alone spends a child on a car item the phone cannot serve.
  '1748.1@-@tools/loop/prescreen.sh@prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork@the device branch compares the surface the probe reported against the categories the profile ties to a surface, so a branch that offers on presence alone must fail the case that keeps the car item verdict (issue #1748)@s|^  if \[ -n "\$device_status" \] && device_probe_answers && device_surface_serves "\$labels"; then$|  if true; then|'
  '1666.1@-@tools/loop/leftovers.sh@run#aSettledRequestIsNotRebased@the pass skips a request whose branch the base already contains, so a pass that rebases it anyway must fail its case (issue #1666)@s|^    if \[ "${ahead:-0}" -eq 0 \]; then$|    if false; then|'
  # 1667.1 — the item keeps its newest attempts and the older names are pruned (issue #1667): without the
  # bound a set-aside item accumulates one branch per pass, which the case that counts them measures.
  '1667.1@-@tools/loop/worktree.sh@worktree#aKeptAttemptSetIsBounded@the set-aside keeps the newest attempts and prunes the rest, so a prune that removes nothing must fail the case that counts them (issue #1667)@s|^  gitr for-each-ref --sort=-refname|  true && gitr for-each-ref --sort=-refname|'
  # 1670.1 — an adoption asks the base whether it carries the branch before it writes that the attempt
  # "was merged" (issue #1670): without the question the closure rests on the adoption report alone, and
  # the item and its request leave every queue on a claim the tree contradicts.
  '1670.1@-@tools/loop/leftovers.sh@leftovers#anAdoptionTheBaseDidNotTakeRefusesTheClosure@an adoption the base did not take refuses the closure (issue #1670)@s|^  if \[ -n "\$unlanded" \]; then$|  if false; then|'
  # 1788.1 — a divergent branch is refused before its commits are replayed onto the base (issue #1788): without the
  # refusal the replay advances the base past origin/<base> and the next run refuses itself.
  '1788.1@-@tools/loop/worktree.sh@land#aReplayThatWouldAdvanceTheBaseIsRefused@a replay onto the base that would leave the base ahead of its remote is refused before writing (issue #1788)@s|^    loop_refuse "adopt-item: replaying |    : "adopt-item: replaying |'
  # 1788.2 — the adoption refuses a commit the run made when its clock ended a child (issue #1788): its
  # `Loop-Interrupted:` trailer marks it as not an answer, and it never reaches the base.
  '1788.2@-@tools/loop/worktree.sh@land#aWipCommitIsNeverAdopted@a commit carrying Loop-Interrupted: is refused by the adoption (issue #1788)@s|^    loop_refuse "branch \$branch is not adopted — its commits carry Loop-Interrupted:|    : "branch \$branch is not adopted — its commits carry Loop-Interrupted:|'
  # 1788.3 — the report names the base publish as a land action a caller owes (issue #1788): without the row a base
  # ahead of its remote is a stop reason in the chain log and nothing a caller can act on.
  '1788.3@-@tools/loop/report.sh@run#theBaseAheadOfItsRemoteIsRefused@the report names the base publish as a land action a caller owes (issue #1788)@s|^if \[ -n "\$base_ahead" \]; then$|if false; then|'
  # 1496.1 — the sweep closes only an item whose *every* naming ref is in the base (issue #1496): without the
  # containment test per ref, a branch a rebase reset closes an item whose remote still carries the attempt.
  '1496.1@-@tools/loop/close-arm.sh@land#aSettledItemIsClosedInsteadOfWorkedAgain@the settled sweep counts every ref that names the item (issue #1496)@s|^        if git -C "\$LOOP_ROOT" merge-base --is-ancestor "\$br" "\$base" 2>/dev/null; then$|        if true; then|'
  # 1496.2 — a contained ref is not a landing (issue #1496): without the witness test a branch a rebase left at the
  # base's own tip closes the item on containment alone, which is how five items were closed on 2026-12-25.
  '1496.2@-@tools/loop/close-arm.sh@land#aSettledItemIsClosedInsteadOfWorkedAgain@a contained ref is not a landing — the base must hold a commit naming the item (issue #1496)@s|^    witness=.*|    witness="" # the mutation closes on containment alone|'
  # 1491.1 — the boundary hands what the forge will take (issue #1491): without the `mergeable` clause a request
  # the forge has not judged yet reads `UNKNOWN`, the CLEAN-only filter drops it, and it is left standing instead of
  # reaching the mergeability wait.
  '1491.1@-@tools/loop/close-arm.sh@leftovers#aCleanRequestIsLanded@the boundary handing the unjudged request to the landing, so a request the forge has not judged yet is left standing instead of reaching the mergeability wait (issue #1491)@s#^    | select((.mergeStateStatus // "") == "CLEAN" or (.mergeable // "UNKNOWN") == "UNKNOWN")$#    | select(.mergeStateStatus == "CLEAN")#'
  # 1496.3 was written and removed the same hour: the witness line's own sed pattern could not be expressed in the
  # record format without escaping that a reader cannot check, and `1496.2` already makes the same statement — the
  # witness test is the invariant, and blanking it closes #44. A record that cannot be read is not a guard.
  # 1511.1 — a path the run%ss own start found clean is taken back by the phase that meets it (issue #1511):
  '1511.1@-@tools/loop/leftovers.sh@leftovers#aCleanStartTakesItsOwnLeftoverDirtBack@a clean start lets the run take its own leftover dirt back (issue #1511)@s|^    loop_start_tree_state$|    : # the mutation reads no start reading|'
  '892.1@-@tools/loop/layout.tsv@driver#noEngineFileExceedsItsBound@the entry row%ss bound set one line below the file%ss length, so a file that outgrows the number its row declares is not refused (issue #892)@s#^run\.sh\t2772\t#run.sh\t2771\t#'
  '1655.1@-@tools/loop/state-item.sh@state#aClosureTheTrackerWasToldToTakeNamesItsCommit@a closure the tracker was told to take names its commit (issue #1655)@s|^  if \[ "\$verdict" = closed \] && \[ "\$closed" = yes \] && \[ -z "\$merged_sha" \]; then$|  if false; then|'
  '13.4@-@tools/loop/run.sh@run#dirtyKeptWorktreeIsARecordedRefusal@the refusal being recorded under the item its branch marker names@s|^    if \[ "$dry_run" -eq 0 \] && \[ -n "$owner_item" \]; then$|    if false; then|'
  '13.11@-@tools/loop/worktree-arm.sh@run#aRetriedStartStopsWithItsOwnReason@the retry'"'"'s own refusal written down instead of the dirt it was retried over@s|^          case "\$start_out" in$|          case "not clean" in|'
  '1294.2@-@tools/loop/review-arm.sh@run#aPassingRoundEndsTheReview@the exit a passing round takes, so the rounds go on past a review that already answered and the next one reads the same report@s|^      return 2$|      return 0|'
  '1292.2@-@tools/loop/review-arm.sh@run#aCutReadingIsRestartedInAFreshSession@the continue a restart takes, so the round is restarted and its fresh session never entered, and the item reads the bound as its own cut@s|^      continue$|      break|'
  '1494.1@-@tools/loop/loop.conf@run#aConflictedRequestIsNotCounted@the count excluding requests recorded as conflicting (issue #1494)@s|^LOOP_OPEN_PRS_CMD=.*$|LOOP_OPEN_PRS_CMD="gh pr list --limit 100 --json number --jq length"|'
  '1749.1@-@tools/loop/run.sh@run#aSheetTheArithmeticSettlesIsAnswered@the verb the recommendation names, dropped so the answer records a shadow and performs no transition (issue #1749)@s#^      park) answer_args=(--park)#      park) answer_args=()#'
  # 1507.1 — a request recorded open is answered again (issue #1507): without the selection the arm asks no
  # recorded-open request of the forge and the resume case reads no ask.
  '1507.1@-@tools/loop/close-arm.sh@land#aRequestRecordedOpenIsAskedAgain@the arm that answers a recorded-open request again (issue #1507)@s|== "request-open")|== "pr-merged")|'
  # 1507.2 — the pass cap the resume answers under, at zero (issue #1507): nothing is asked of the forge, so the run's
  # end leaves the record it wrote a moment earlier for a person. The case names both moments, so the second never happens.
  '1507.2@-@tools/loop/close-arm.sh@run#aBoundEndedChildWithCommitsEndsDone@the pass cap that lets the resume answer a recorded-open request, so the run ends leaving the request it just wrote unasked (issue #1507)@s|^  max_passes=\$(loop_conf_value LOOP_REQUEST_OPEN_MAX_PASSES)$|  max_passes=0|'
  # 1507.3 — the branch the item's own record carries (issue #1597's delivery path, `run.sh:2506`): without it the resume
  # answers about whatever request its number happens to name and the branch it lands is not the one the item published.
  '1507.3@-@tools/loop/run.sh@run#aBoundEndedChildWithCommitsEndsDone@the branch a delivered item record names, so the resumed landing answers about the head the forge reads for another request (issues #1597, #1507)@s| --landing-check "" --landing-branch "\$delivery_branch"| --landing-check ""|'
  # 1759.1 — a bound that ends an item whose branch the run committed is cut `resumable` (issue #1759). The
  # mutation writes the plain `bound` class again, so the successor is given nothing to act on and the item is the
  # cut it was: the work stays where the bound stopped it and is paid for a second time.
  '1759.1@-@tools/loop/run.sh@run#aBoundEndedItemsBranchIsContinuedByTheNextStart@the class a bound leaves on an item whose branch carries the work, so the successor re-cuts from the base and pays the same bound twice (issue #1759)@s|^        resumable_class=1$|        resumable_class=0|'
  # 1759.2 — the arm asks for the branch a bound left (issue #1759). The mutation drops the attempt, so the start
  # meets the item's own branch unasked and sets it aside: the commits are kept under a leftover name and the
  # successor derives the same route again from a fresh cut.
  '1759.2@-@tools/loop/worktree-arm.sh@run#aBoundEndedItemsBranchIsContinuedByTheNextStart@the attempt the arm hands the start for a branch a bound left, so the branch is set aside and the successor re-cuts from the base (issue #1759)@s|attempt_args=(--attempt "fix/issue-\$issue-\$slug")|attempt_args=()|'
  # 1759.3 — the verb continues a branch the caller asked for (issue #1759). The mutation takes the arm out, so an
  # interrupted branch is set aside whatever the caller passed and the class names a continuation that never
  # happens.
  '1759.3@-@tools/loop/worktree.sh@run#aBoundEndedItemsBranchIsContinuedByTheNextStart@the start continuing a branch the caller asked for, so a branch a bound left is set aside and its work is applied to a fresh cut instead (issue #1759)@s|^    elif \[ "\$state" = "interrupted" \] && \[ "\$attempt" = "\$branch" \]; then$|    elif false; then|'
  # 1759.4 — the item record's vocabulary accepts the fifth cut class (issue #1759). The mutation takes it out of
  # the pairing, so the write that carries the class is refused and the item records no class at all.
  '1759.4@-@tools/loop/state-item.sh@run#aBoundEndedItemsBranchIsContinuedByTheNextStart@the fifth cut class the item record accepts, so the run cannot write the class its branch decided (issue #1759)@s#cut:bound|cut:resumable|cut:child-failed#cut:bound|cut:child-failed#'
  # 1759.5 — the same read against the case that pinned the *patch* before this change: the branch head is the run's
  # marked commit and the work is inside it, which is what the restated assertions of that case read. The record
  # names the arm's ask, so a mutation of it reddens the assertions that case now carries and not only the new case.
  '1759.5@-@tools/loop/worktree-arm.sh@run#aBoundEndedItemsKeptWorkIsResumedByTheNextStart@the attempt the arm hands the start, so the resumption case reads a branch re-cut from the base with the work only in a patch (issue #1759)@s|attempt_args=(--attempt "fix/issue-\$issue-\$slug")|attempt_args=()|'
  # 1773.1 — the in-flight exclusion holds an item only on a live claim (issue #1773): `status/in-flight` is a person's
  # marker the loop never writes, and without a live run behind it — `agent/in-progress` or the run's own record — it
  # excludes nothing. The mutation drops the live-claim test, so the bare marker excludes again and the item that
  # should be screened is held.
  '1773.1@-@tools/loop/prescreen.sh@prescreen#aBareInFlightMarkerIsNotAHold@the in-flight exclusion holding an item only on a live claim, never on the bare marker a person wrote (issue #1773)@s|^  elif \[ "\$status" = "\$inflight_status" \] \&\& \[ -n "\$inflight_status" \] \&\& \[ "\$claimed_live" -eq 1 \]; then$|  elif [ "$status" = "$inflight_status" ] \&\& [ -n "$inflight_status" ]; then|'
  # 1765.1 — the land queue names only a branch the forge holds (issue #1765): without the remote question a
  # local branch nobody published is named as a landing every pass.
  '1765.1@-@tools/loop/report.sh@report#aBranchTheForgeDoesNotHoldIsNoAction@the forge check that keeps an unpublished branch out of the land action (issue #1765)@s|^  git -C "\$LOOP_ROOT" ls-remote --exit-code --heads origin "refs/heads/\$branch" >/dev/null 2>&1 \|\| continue$|  : # the mutation skips the forge check|'
  # 1765.2 — a branch whose item already landed on the base is superseded (issue #1765): without the base-landed
  # question a competing branch is named as a landing beside the fix that landed.
  '1765.2@-@tools/loop/report.sh@report#aLandedItemsBranchIsNoAction@the base-landed check that keeps a superseded branch out of the land action (issue #1765)@s|^  if \[ -n "\$owner" \] && git -C "\$LOOP_ROOT" log --format=%s "\${base:-HEAD}" 2>/dev/null \| grep -Fq "(#\$owner)"; then$|  if false; then|'
  # 1531.1 — the leftover patch leaves out the change directory the run copied in (issue #1531): without the
  # exclusion the patch carries every untracked path of the item's prepared change again.
  '1531.1@-@tools/loop/leftovers.sh@run#thePatchCarriesOnlyWhatTheItemWrote@the copied-in change directory left out of the leftover patch (issue #1531)@s|^      if \[ -n "\$change" \]; then$|      if false; then|'

  # 1551.1 — the boundary closes the item of a merged request on its merge commit (issue #1551): a pass that reads
  # no merged requests leaves the finished item open and eligible as work.
  '1551.1@-@tools/loop/close-arm.sh@land#aMergedRequestClosesItsItem@the boundary closes the item of a merged request on its merge commit, so a pass that reads no merged requests must fail the case that closes one (issue #1551)@s|^  merged=\$(gh pr list --state merged.*$|  merged="[]"|'
  # 1551.2 — a merged request whose branch names no item closes nothing (issue #1551): without the guard the
  # request number is used as an item number, so an unrelated item can be closed.
  '1551.2@-@tools/loop/close-arm.sh@land#aMergedRequestClosesItsItem@a merged request whose branch names no item must close nothing, so the request number must not stand in for an item number (issue #1551)@s|^    \[ -n "\$issue" \] \|\| continue$|    [ -n "$issue" ] \|\| issue="$number"|'
  # 1813.1 — a cancelled base run answers no opinion (issue #1813). The mutation drops `cancelled` from the note arm,
  # so a superseded pipeline is refused as a red base at exit 3 and the case's first assertion fails.
  '1813.1@-@tools/loop/run.sh@run#aCancelledBaseRunIsNotARedBase@cancelled admitted beside skipped as no opinion on the base (issue #1813)@s#|skipped|cancelled) loop_note#|skipped) loop_note#'
  # 1737.1 — the repair step the pre-screen runs before its readiness check (issue #1737). Without it a tier-B item
  # whose change documents live only in its kept patch is refused `change-unreadable` and never reaches the queue.
  '1737.1@-@tools/loop/prescreen.sh@prescreen#theKeptPatchRestoresTheChangeItsReadinessRefused@the repair step the pre-screen runs before its readiness check (issue #1737)@s|^    bash "\$LOOP_DIR/worktree.sh" repair .*$|    : # mutated|'
  # 1537.1 — the six counts have one derivation in the core (issue #1537): without the falsified arm the
  # mis-diagnosed count reads zero and every surface that prints it disagrees with the case's expected counts.
  '1537.1@-@tools/loop/core/Report.java@report#theSixCountsHaveOneSpelling@the core derivation of the mis-diagnosed count (issue #1537)@s|^                case "falsified":$|                case "not-falsified":|'
)

# Six records were removed on 2026-12-24 because no case could observe them, and a record whose case has no row is not a
# guard: `mutation#everyDeclaredRecordApplies` proves a pattern still matches its file, never that a case watches it.
# Each is named with what it protected, so the coverage can be restored by writing the case:
#   13.4   the refusal of a dirty kept worktree being recorded under its item (#1581 replaced the refusal with a commit,
#          and `run#dirtyKeptWorktreeIsCommittedOnTheItemsBranch` does not observe that site)
#   13.11  a retried start stopping with its own reason — the live behaviour is
#          `run#aRetriedStartContinuesTheAttemptItFound`, which does not run the mutated branch
#   1294.2 a passing review round ending the round loop; 1292.2 a cut reading restarted in a fresh session — the review
#          arm has no `run#` case at all, which is the gap to close before either can come back
#   1494.1 the in-flight ceiling excluding CONFLICTING requests — #1494 closed, and what landed instead was
#          `LOOP_MAX_IN_FLIGHT` raised to 20 (`loop.conf` says so in its own words); the rule it guarded does not exist
#   1487.1 the boundary pre-screen not paid below the item floor — #1487 is still open and nothing implements it
# Two records were retargeted in the same pass, to the cases that measure their behaviour today: 13.3 and 90.1.

# The harness's two probes: they prove the harness's own guards can fail, on a throwaway copy of the engine
# (`tools/loop/tests/loop-mutations-selftest.sh`). A probe is a mutation like any other, with a deliberately wrong or
# deliberately harmless shape.
PROBE_RECORDS=(
  'probe-no-apply@-@tools/loop/state.sh@state#initAndShowRoundTrips@a pattern that matches nothing@s|^# this line is not in the file$|# mutation|'
  'probe-stays-green@-@tools/loop/report.sh@report#headerAndTableShape@a real edit no case in the set asserts@s|^set -uo pipefail$|&\n# a probe as a second line|'
  # 43.x — the environment a kept worktree records, which the gate itself must run under (measured 2026-10-23,
  # issue #267: a hand-run gate in the worktree died at configuration in 21 s, having executed no test, because
  # only `run.sh` sourced the file).
  '257.1@-@tools/loop/gate.sh@gate#runsUnderTheWorktreeEnvironment@the worktree environment the gate itself runs under@s|^if \[ -f "\$LOOP_ROOT/.pi/loop-env.sh" \]; then$|if false; then|'
)

# `--from-git <base>` adds the paths a change touched to the file set, from the same two sources the loop's gate
# reads: the diff against the base, and the working tree's own state (a change that is not committed yet).
if [ -n "$from_git" ]; then
  git_paths=$(git diff --name-only "$from_git" 2>/dev/null) || {
    printf 'loop-mutations: --from-git %s is not a base git can diff this working tree against\n' "$from_git" >&2
    exit 2
  }
  status_paths=$(git status --porcelain 2>/dev/null | sed 's/^...//')
  while IFS= read -r _wanted; do
    [ -n "$_wanted" ] || continue
    case "$files" in *" $_wanted "*) continue ;; esac
    files="$files$_wanted "
  done < <(printf '%s\n' "$git_paths" "$status_paths")
fi

# The selection is the record's label against `--only` *and* its file against the file set: the two filters are
# independent, and a record has to pass both to run.
selected() { # selected <label> <file>
  if [ -n "$only" ]; then
    case " $only " in *" $1 "*) ;; *) return 1 ;; esac
  fi
  if [ "$files" != " " ]; then
    case "$files" in *" $2 "*) ;; *) return 1 ;; esac
  fi
  return 0
}

# What a filter selected, against what the harness declares — counted before anything is mutated, because a
# selection of zero records is the one answer that must not look like a pass: a caller who mistyped a path would
# otherwise read exit 0 as "the change's records all held".
declared=${#MUTATIONS[@]}
picked=0
for record in "${MUTATIONS[@]}"; do
  IFS='@' read -r _label _fifo _file _case _desc _exprs <<< "$record"
  selected "$_label" "$_file" && picked=$((picked + 1))
done
if [ "$picked" -eq 0 ] && { [ -n "$only" ] || [ "$files" != " " ]; }; then
  printf 'loop-mutations: the selection names no record of the %s declared — a run that mutates nothing would report success, so this is a refusal (--list shows what each record owns)\n' "$declared" >&2
  exit 2
fi
if [ -n "$only" ] || [ "$files" != " " ]; then
  printf 'loop-mutations: selected %s of %s records' "$picked" "$declared" >&2
  [ -n "$only" ] && printf ' (labels: %s)' "$only" >&2
  [ "$files" != " " ] && printf ' (files:%s)' "${files% }" >&2
  printf '\n' >&2
fi

# The budget (issue #1324): one number for the whole run, and two readings of it. A selection *projected* past it is refused
# before a single record is applied, because a caller that asked for a ceiling wants the answer now and not in an hour; a run
# that reaches the ceiling mid-way stops where it is and names the records it did not reach. `LOOP_MUTATIONS_SECONDS_PER_RECORD`
# is the estimate the projection uses and it is a profile value: a project whose cases are cheaper or dearer than this one's
# sets its own rather than editing this line. A probe is not the set — it applies one record and ignores the selection — so it
# is not projected: at 555 declared records the whole-set projection would refuse the harness's own guard before it ran (#1341).
if [ -z "$budget" ]; then
  budget=$(grep -E '^LOOP_MUTATIONS_BUDGET=' "$root/tools/loop/loop.conf" 2>/dev/null | tail -1 | cut -d= -f2- | tr -d '"')
fi
case "$budget" in ''|*[!0-9]*) budget=900 ;; esac
per_record=$(grep -E '^LOOP_MUTATIONS_SECONDS_PER_RECORD=' "$root/tools/loop/loop.conf" 2>/dev/null | tail -1 | cut -d= -f2- | tr -d '"')
case "$per_record" in ''|*[!0-9]*) per_record=30 ;; esac
if [ "$budget" -gt 0 ] && [ "$list_only" -eq 0 ] && [ "$check" -eq 0 ] && [ -z "$probe" ]; then
  projected=$(( picked * per_record ))
  if [ "$projected" -gt "$budget" ]; then
    printf 'MUTATION-BUDGET: %s record(s) at %ss each is about %ss, past the %ss one run may take — nothing was applied; narrow the selection (--only, --files) or raise LOOP_MUTATIONS_BUDGET\n' \
      "$picked" "$per_record" "$projected" "$budget" >&2
    exit 3
  fi
fi

if [ "$list_only" -eq 1 ]; then
  for record in "${MUTATIONS[@]}"; do
    IFS='@' read -r label _fifo file case_name desc _exprs <<< "$record"
    selected "$label" "$file" || continue
    printf '%s\t%s\t%s\n' "$label" "$case_name" "$desc"
  done
  exit 0
fi

scratch_root="${TMPDIR:-$root/.pi/tmp}"
mkdir -p -- "$scratch_root" 2>/dev/null || { echo "loop-mutations: cannot create the scratch root $scratch_root" >&2; exit 2; }
scratch=$(mktemp -d "$scratch_root/loop-mutations.XXXXXX") || { echo "loop-mutations: cannot create a scratch directory under $scratch_root" >&2; exit 2; }
# Named once, so a caller can see where the backups of the files it is about to mutate went (issue #234).
printf 'loop-mutations: scratch %s\n' "$scratch" >&2
# The transcript goes to stdout and, with `--out`, to a file as well: `exec > >(tee …)` keeps this shell
# the one that counts (a pipeline per report would increment the counters in a subshell and lose them).
if [ -n "$out" ]; then exec > >(tee -a "$out"); fi
current_backup=""
current_file=""

# The two directions of the one thing this harness must not get wrong: the tree it mutates is the tree that
# proves a change, so a backup that did not land (a full filesystem is the measured cause, 2026-10-21) stops the
# harness *before* anything is mutated, and a restore refuses a backup that is empty or does not match what it
# wrote (issue #234).
backup_file() { # backup_file <file> <backup>
  cp -- "$1" "$2" 2>/dev/null || true
  if [ ! -s "$2" ]; then
    printf 'loop-mutations: could not back up %s into %s (a full filesystem is the measured cause) — nothing was mutated\n' \
      "$1" "$2" >&2
    exit 2
  fi
}
restore_file() { # restore_file <backup> <file>
  if [ ! -s "$1" ]; then
    printf 'loop-mutations: refusing to restore %s from a backup that is empty or missing (%s) — the backup did not land, so the file it protects is left alone\n' \
      "$2" "$1" >&2
    exit 2
  fi
  cp -- "$1" "$2" 2>/dev/null || { printf 'loop-mutations: could not restore %s from %s\n' "$2" "$1" >&2; exit 2; }
  cmp -s "$1" "$2" || { printf 'loop-mutations: %s does not match %s after the restore\n' "$2" "$1" >&2; exit 2; }
}

cleanup() {
  # A killed harness must not leave a mutation in the tree: the case that would catch it is the one this
  # file runs, and the next suite run would fail for a reason nobody is looking for. A backup that did not
  # land cannot restore anything, and saying so is all this path may do (issue #234).
  if [ -n "$current_backup" ] && [ -n "$current_file" ]; then
    if [ -s "$current_backup" ]; then
      cp -- "$current_backup" "$current_file" 2>/dev/null ||
        printf 'loop-mutations: the interrupted mutation could not be restored into %s — its backup is %s\n' \
          "$current_file" "$current_backup" >&2
    else
      printf 'loop-mutations: the interrupted mutation has no backup for %s — check it by hand against git\n' \
        "$current_file" >&2
    fi
  fi
  rm -rf "$scratch"
}
trap cleanup EXIT

# `--check`: each selected record's expressions applied to a copy of the file the record names, and reported when
# one of them changes nothing. Reported per record and not per expression — one stale expression is enough to make
# the record mutate less than it declares, and `RED` for a partly applied mutation is the silent half of the same
# lie. `$checked` counts the records whose file exists, so the summary is the set that was actually looked at and
# not the set that was declared.
if [ "$check" -eq 1 ]; then
  checked=0
  stale=0
  for record in "${MUTATIONS[@]}"; do
    IFS='@' read -r label _fifo file _case _desc exprs <<< "$record"
    selected "$label" "$file" || continue
    path="$engine/${file#tools/loop/}"
    if [ ! -f "$path" ]; then
      printf 'MUTATION-PATTERN-NOFILE %s  %s (the record names a file the engine does not have)\n' "$label" "$file" >&2
      stale=$((stale + 1))
      continue
    fi
    probe="$scratch/check.$(printf '%s' "$label" | tr -c 'A-Za-z0-9._-' '_')"
    cp -- "$path" "$probe" 2>/dev/null || {
      printf 'loop-mutations: could not copy %s to check its records — nothing was mutated\n' "$path" >&2
      exit 2
    }
    record_stale=0
    while IFS= read -r expr; do
      [ -n "$expr" ] || continue
      cp -- "$probe" "$probe.prev" || { printf 'loop-mutations: could not copy %s for the check\n' "$probe" >&2; exit 2; }
      sed -i "$expr" "$probe"
      if cmp -s "$probe.prev" "$probe"; then
        record_stale=1
        break
      fi
    done < <(printf '%s\n' "$exprs" | sed 's/;;/\n/g')
    checked=$((checked + 1))
    if [ "$record_stale" -eq 1 ]; then
      printf 'MUTATION-PATTERN-STALE %s  %s (an expression of this record names no line of this file — fix the record, not the case)\n' "$label" "$file" >&2
      stale=$((stale + 1))
    fi
  done
  if [ "$stale" -ne 0 ]; then
    printf 'loop-mutations: %s of %s checked records no longer apply — the set is stale\n' "$stale" "$checked"
    exit 1
  fi
  printf 'loop-mutations: all %s cases passed — every selected record applies to the file it names\n' "$checked"
  exit 0
fi

red=0
not_noticed=0
failed=0

# What the pass spent, and what it still owes. Milliseconds, from `date`'s sub-second field where the host has one
# (`date +%s%3N` is a GNU extension; a host whose `date` prints something else answers in whole seconds — a coarse
# figure rather than a wrong one), the same shape the suite's own report uses (issue #782).
now_ms() {
  local t
  t=$(date +%s%3N 2>/dev/null)
  case "$t" in ''|*[!0-9]*) t=$(( $(date +%s) * 1000 )) ;; esac
  printf '%s' "$t"
}
figure_s() { printf '%s.%s' "$(( $1 / 1000 ))" "$(( ($1 % 1000) / 100 ))"; }
pass_started=$(now_ms)
red_ms=0
green_ms=0
green_runs=0
green_queued=0
ran_records=0
# A queued record waits here from its restore to the end of the pass: `label` and the `case` its green run answers.
green_label=()
green_case=()

# A fifo that releases each blocked child a moment after it starts (its `.ready` marker), so the wrapper has a
# window in which to write and the write is observable. The path is absolute: a child runs with its own cwd.
release_fifo() {
  local fifo="$1" last="" stamp marker="$1.ready"
  for _ in $(seq 1 600); do
    if [ -f "$marker" ]; then
      stamp=$(stat -c '%y' "$marker" 2>/dev/null)
      if [ -n "$stamp" ] && [ "$stamp" != "$last" ]; then
        last="$stamp"
        sleep 0.2
        timeout 3 sh -c "printf '\n' > '$fifo'" 2>/dev/null || true
      fi
    fi
    sleep 0.02
  done
}

run_case() { # run_case <case> <fifo|->  → 0 the case passed, non-zero it failed
  local case_name="$1" fifo="$2" status writer=""
  case_log="$scratch/case.out"; : > "$case_log"
  if [ "$fifo" != "-" ]; then
    release_fifo "$fifo" &
    writer=$!
    PI_STUB_WAIT="$fifo" LOOP_ENGINE="$engine" LOOP_CONF="$engine/loop.conf" \
      timeout "$case_timeout" bash "$root/tools/loop/tests/loop-selftest.sh" --case "$case_name" >"$case_log" 2>&1
  else
    LOOP_ENGINE="$engine" LOOP_CONF="$engine/loop.conf" \
      timeout "$case_timeout" bash "$root/tools/loop/tests/loop-selftest.sh" --case "$case_name" >"$case_log" 2>&1
  fi
  status=$?
  if [ -n "$writer" ]; then kill "$writer" 2>/dev/null; pkill -P "$writer" 2>/dev/null || true; fi
  return "$status"
}

# The assertion a red case failed on, and when: a `RED` line that names only the case is a label a reader has to
# re-run to check, and the round-1 review of #674 read the evidence as one that carried no failing message and no
# timestamp.
# The line to quote is the one the case **failed** on, and the suite's `<case>| ` prefix carries every line the case
# printed, so the first match is the case's first output line — its fixture's (record `29.8`'s `git init` progress line
# was what it quoted, issue #964). A case signals failure by calling `fail`
# (`tools/loop/tests/loop-cases.sh:1322`), which prints its message indented by two spaces and exits at once, so the
# assertion is the first line of the last **run** of indented lines in that prefixed text. Not the tail of the dump
# `--- <case>[<slot>] (exit <status>)` the suite repeats for a failed case
# (`tools/loop/tests/loop-selftest.sh:803`): that dump's tail is the refusal's payload, and it precedes the `FAIL
# <case>` line the pool prints after it (`:1005`).
# A case that printed no assertion at all (killed at its bound, or exiting non-zero without `fail`) has no indented
# line to read, and is answered with the last line it printed — said to be that, rather than the message it failed on.
# The log line the reason was read from is printed beside the timestamp so a reader finds the quoted text in the
# case's log instead of re-running the record.
case_reason() {
  [ -s "${case_log:-}" ] || return 0
  awk '
    /^[^|]*\|  / {
      if (!run) { n = NR; why = $0; sub(/^[^|]*\|  */, "", why); run = 1 }
      last = NR; tail = $0; sub(/^[^|]*\| /, "", tail)
      next
    }
    /^[^|[:space:]]*\| / {
      last = NR; tail = $0; sub(/^[^|]*\| /, "", tail)
      run = 0
      next
    }
    { run = 0 }
    END {
      if (n) printf "case log line %d: %s\n", n, substr(why, 1, 240)
      else if (last) printf "case log line %d, the last line the case printed: %s\n", last, substr(tail, 1, 240)
    }' "$case_log"
}

apply_mutation() { # apply_mutation <file> <backup> <expressions separated by ;;>
  local file="$1" backup="$2" exprs="$3" expr
  backup_file "$file" "$backup"
  while IFS= read -r expr; do
    [ -n "$expr" ] || continue
    sed -i "$expr" "$file"
  # `printf '%s\n'`: a line without a trailing newline makes `read` return non-zero and the loop body would
  # never run — the mutation would then be reported as "did not apply" and the harness would be blamed.
  done < <(printf '%s\n' "$exprs" | sed 's/;;/\n/g')
}

one_mutation() { # one_mutation <record>
  local record="$1"
  local label fifo file case_name desc exprs backup started elapsed result red_reason
  IFS='@' read -r label fifo file case_name desc exprs <<< "$record"
  selected "$label" "$file" || return 0
  ran_records=$((ran_records + 1))
  started=$(now_ms)

  # The mutation is applied to the *engine* directory, which is this repository's `tools/loop` by default and
  # a throwaway copy when the harness's own self-test drives it (`--engine`). The case then runs against the
  # same directory, so what it notices is the mutation, not a stale copy.
  local rel="${file#tools/loop/}"
  local path="$engine/$rel"
  [ -f "$path" ] || { printf 'MISSING-FILE %s %s\n' "$label" "$file"; failed=$((failed + 1)); return 0; }

  local fifo_path="-"
  if [ "$fifo" != "-" ]; then
    fifo_path="$scratch/$fifo.fifo"
    rm -f "$fifo_path" "$fifo_path.ready"; mkfifo "$fifo_path"
  fi

  backup="$scratch/$label.$(basename "$file")"
  current_file="$path"; current_backup="$backup"
  apply_mutation "$path" "$backup" "$exprs"

  if cmp -s "$path" "$backup"; then
    elapsed=$(( $(now_ms) - started ))
    printf 'MUTATION-DID-NOT-APPLY %s  %s (the pattern no longer matches — fix the mutation, not the case) [%s ms]\n' \
      "$label" "$path" "$elapsed"
    not_noticed=$((not_noticed + 1))
    restore_file "$backup" "$path"; current_file=""; current_backup=""
    return 0
  fi

  # The result line is written **after** the restore, so its figure is the red run and the restore together (a
  # reader who adds the pass's two figures gets what the pass cost). The reason line stays immediately below the
  # `RED` line it belongs to.
  if run_case "$case_name" "$fifo_path"; then
    result=$(printf 'GREEN  %s  %s   <-- the case did not notice the mutation' "$label" "$case_name")
    not_noticed=$((not_noticed + 1))
  else
    result=$(printf 'RED    %s  %s   (%s)' "$label" "$case_name" "$desc")
    red_reason="$(case_reason)"
    red=$((red + 1))
  fi

  restore_file "$backup" "$path"
  current_file=""; current_backup=""
  elapsed=$(( $(now_ms) - started ))
  red_ms=$((red_ms + elapsed))
  printf '%s [%s ms]\n' "$result" "$elapsed"
  [ -z "${red_reason:-}" ] || printf '       %s — %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$red_reason"
  red_reason=""

  # The green run is deferred: the restore above is byte-exact, and a case run against the restored tree answers for
  # every record that names it in this pass.
  green_label+=("$label")
  green_case+=("$case_name")
  green_queued=$((green_queued + 1))
  [ "$fifo_path" = "-" ] || rm -f "$fifo_path" "$fifo_path.ready"
  return 0
}

# The greens: one run of each distinct case the pass queued, in a pool of `--green-jobs` single-case invocations.
# The tree is restored and byte-identical when this runs (the last record's restore is proven before it returns), so
# a queued case that is red here is red on the tree the pass started from — which is what `RESTORE-FAILED` says, and
# every record that queued that case is answered with one line of its own.
flush_greens() {
  [ "${#green_case[@]}" -gt 0 ] || return 0
  local started i j slot case_name label status idx
  local -a distinct=() which=() state=() log=() batch_pid=() batch_idx=()
  local -A seen=()
  started=$(now_ms)
  for i in "${!green_case[@]}"; do
    case_name="${green_case[$i]}"
    if [ -z "${seen[$case_name]:-}" ]; then
      seen[$case_name]="${#distinct[@]}"
      distinct+=("$case_name")
    fi
    which[$i]="${seen[$case_name]}"
  done
  slot=0
  while [ "$slot" -lt "${#distinct[@]}" ]; do
    batch_pid=(); batch_idx=()
    j=0
    while [ "$j" -lt "$green_jobs" ] && [ "$slot" -lt "${#distinct[@]}" ]; do
      case_name="${distinct[$slot]}"
      log[$slot]="$scratch/green.$slot.out"
      LOOP_ENGINE="$engine" LOOP_CONF="$engine/loop.conf" \
        timeout "$case_timeout" bash "$root/tools/loop/tests/loop-selftest.sh" --case "$case_name" \
        >"${log[$slot]}" 2>&1 &
      batch_pid+=($!)
      batch_idx+=("$slot")
      j=$((j + 1)); slot=$((slot + 1))
    done
    for j in "${!batch_pid[@]}"; do
      wait "${batch_pid[$j]}" 2>/dev/null
      state[${batch_idx[$j]}]=$?
    done
  done
  for i in "${!green_case[@]}"; do
    label="${green_label[$i]}"; case_name="${green_case[$i]}"; idx="${which[$i]}"
    if [ "${state[$idx]:-1}" = "0" ]; then
      printf 'restore %s %s green again\n' "$label" "$case_name"
    else
      printf 'RESTORE-FAILED %s  %s stayed red after the restore\n' "$label" "$case_name"
      case_log="${log[$idx]}"
      printf '       %s — %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(case_reason)"
      failed=$((failed + 1))
    fi
  done
  green_ms=$((green_ms + $(now_ms) - started))
  green_runs=$((green_runs + ${#distinct[@]}))
  green_label=(); green_case=()
}

if [ -n "$probe" ]; then
  case "$probe" in
    no-apply) record="${PROBE_RECORDS[0]}" ;;
    stays-green) record="${PROBE_RECORDS[1]}" ;;
    empty-backup)
      # A backup that did not land must not be copied over the file it protects: this probe has the shape the
      # full /tmp gave the harness on 2026-10-21 (issue #234), and must end the harness with exit 2. The file it
      # protects is the caller's when `LOOP_MUTATIONS_PROBE_VICTIM` names one, so a test can look at it after
      # the harness has exited.
      victim="${LOOP_MUTATIONS_PROBE_VICTIM:-$scratch/empty-backup.victim}"
      printf 'the tree\n' > "$victim" || { echo "loop-mutations: the probe cannot write $victim" >&2; exit 2; }
      : > "$scratch/empty-backup.backup"
      restore_file "$scratch/empty-backup.backup" "$victim"
      printf 'probe empty-backup: the restore was NOT refused (the victim now holds %s bytes)\n' \
        "$(wc -c < "$victim" | tr -d ' ')"
      exit 0
      ;;
    *) echo "loop-mutations: unknown probe $probe" >&2; exit 2 ;;
  esac
  # A probe is the harness's own guard, not a record of the set: a file set must not silently switch it off.
  files=" "
  one_mutation "$record"
  flush_greens
  printf '\nprobe %s: red %s · not-noticed %s · failed %s\n' "$probe" "$red" "$not_noticed" "$failed"
  [ "$not_noticed" -eq 0 ] || exit 1
  exit 0
fi

for record in "${MUTATIONS[@]}"; do
  one_mutation "$record"
done
flush_greens

printf '\nred-when-mutated: %s · not-noticed: %s · restore-failures: %s\n' "$red" "$not_noticed" "$failed"
# The figures the report reads: what a pass cost and where. `red` is every red run with its restore, `green` the
# deferred pool, and the two together are under `total` (which also carries the startup, the selection and the
# backups). A pass whose figures are not printed is a pass nobody can say the cost of.
printf 'loop-mutations: %s record(s), %s green run(s) of %s queued — red %s s, green %s s, total %s s\n' \
  "$ran_records" "$green_runs" "$green_queued" "$(figure_s "$red_ms")" "$(figure_s "$green_ms")" \
  "$(figure_s $(( $(now_ms) - pass_started )))"
[ "$failed" -eq 0 ] || exit 1
[ "$not_noticed" -eq 0 ] || exit 1
exit 0
  # 1487.1 — the floor rule's first step refuses a boundary pre-screen below the floor plus the recorded boundary
  # cost (issue #1487): without the comparison a run near its deadline pays for a reading it cannot use.
  # 1844.1 — the stall clock reads the worktree as well as the stream (issue #1844). A worker's poll is `sleep 600;
  # tail …`: one call every ten minutes, each writing the stream inside the recorded window, so a clock that reads only
  # the stream's mtime never reaches its bound however long the poll runs — measured 2026-12-30 on #1790, whose event
  # stream ends on that call repeated, cut at the wall-clock cap instead of by the guard meant to end a poller in
  # minutes. The mutation drops the progress clock — the arithmetic before the fix — so the child the guard was meant
  # to end is read as working, and the case that names the invariant goes red.
