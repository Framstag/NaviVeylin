#!/usr/bin/env bash
# state.sh — the run's state, its budget and its lock. The only writer of `.pi/issue-loop/run.json`.
#
# The state is what survives an interrupt: the budget, the base commit, the queue, the finished items
# and every step boundary. It lives under `.pi/` (machine-local, gitignored, never committed) and this
# script is its only writer, so a field that disagrees with the run was edited by hand — which is
# reported as a drift warning rather than silently obeyed (design D5).
#
# `init` replaces the whole state, so it keeps the state it replaces first: the file is copied under the run's
# own start time into the runs directory (`runs/` beside the state file, or `LOOP_RUNS_DIR` when the project
# records one), which is what lets `report.sh --state <file>` still describe a finished run after the next run
# has started (issue #207). A state that never recorded a stop reason is announced on stderr first: a crashed
# run is still restartable, but not silently.
#
# `next` exits 3 whenever the run may not start another item, and that exit code — not a caller's
# arithmetic — is the authority on whether an item may start: the item cap, the deadline, an empty queue, the
# recorded streak of consecutive refusals (`LOOP_REFUSAL_STREAK_STOP`, two when a project records none), or a
# remaining time below the next item's floor, which is derived from the cheapest wall time this run recorded for a
# finished item; `LOOP_ITEM_FLOOR_MINUTES` is the whole floor of a run with no such measurement (design D5,
# invariant 3). A block the run's own bound caused is not a refusal and holds no pair (issue #786): what the pair
# is read for is the prediction that the
# next item fails the same way, and a bound says nothing about the next item, which starts a fresh worker on a
# fresh tree. Exit 5 is a refusal that
# must not be retried inside the same reasoning: the lock is held, or the base has moved (design D12, D4).
#
# One condition is neither a stop nor a refusal: a hold (exit 6). The run may not start an item *yet* because
# something outside it — the provider's own quota, read through the project's `LOOP_QUOTA_CMD` — says so, and a
# wait clears it; `next` names the instant on its last line and `run.sh` pauses until then and asks again. A pause
# is not work, so it is **not** spent budget: `hold` moves the deadline with it.
#
# Exit: 0 ok, 2 usage, 3 stop, 5 refuse, 6 hold.
#
# Usage:
#   state.sh init --items N --minutes M [--review on|off] [--may-close yes|no]
#                 [--max-decisions N] [--max-review-rounds N] [--base <sha>] [--slot N]
#     `--slot N` names which slot's run the call is about (issue #1402): slot 1 is the `run.json` a single run has
#     always written, slot N>1 the same names with `-N`. Every command takes it, so `show --slot 2` is how a person
#     reads the second slot's record.
#     `--base` defaults to the base branch's commit (`LOOP_BASE_REF`, `main` when unset), never the project
#     tree's checked-out commit.
#   state.sh show [--slot N]
#   state.sh get <jq-path>              # e.g. `get run.base`
#   state.sh set-base <commit>          # a finished attempt merged onto the base advances it
#   state.sh base-red --from <file> [--base <sha>]
#                         # the red the run's base already carried, as a gate measured it (issue #921):
#                         # a JSON object of step → the case names that failed there, which `gate.sh` subtracts
#                         # from its own tally so a carrier is charged to no item. One reader of the shape serves
#                         # this call and `base-red-step`.
#   state.sh base-red-step --from <file> --base <sha> [--step <command>]
#                         # one step's base state, measured by the gate that first needed it (issue #944): the
#                         # measurement is merged into `run.baseRed` and `run.baseRedBase` names the commit it was
#                         # taken on, so a record taken after the run started is dated like the one the start took
#   state.sh base-red-attempt --step <command> --base <sha>
#   state.sh roll-comment <issue> [--id <comment-id>]   # the id of the item's one rolling state comment
#                         # the attempt a gate notes **before** it measures (issue #1290): an answer is
#                         # written only when the measurement returns one, so an overrun or a round ended
#                         # with its gate left no note and the same run paid the suite a second time
#   state.sh base-red-used --step <command> --count <n> [--step … --count …]
#                         # what a gate subtracted because the base already had it, so the record says which reds
#                         # were carried instead of charged (issue #921)
#   state.sh stop <reason>              # the condition that ended the run, as `next` names it
#   state.sh hold --seconds N [--reason TEXT]
#                         # a wait a condition outside the run imposed: the deadline moves with it, so the pause
#                         # is not spent budget, and the wait is kept in the run's record beside its stop
#   state.sh next                       # the next candidate; exit 3 when the run may not continue, 6 to wait
#   state.sh tick [--in-flight-max N] [--open-prs N]
#                        # the next **ready** candidate: the budget's answer, then `.live[].lock` and the bound on
#                        # work in flight (LOOP_MAX_IN_FLIGHT); exit 3 and a sentence when nothing is ready or the
#                        # bound is reached — what `run.sh` asks, and `next` stays as the budget's own reading
#   state.sh queue                      # read the queue as JSON on stdin (prescreen writes it)
#   state.sh prescreen-failed <status>  # the pre-screen at the item boundary could not be taken: its exit status is
#                         # recorded on the run and the queue the run holds is left untouched (issue #1472)
#   state.sh start <issue> --change <name>
#   state.sh record-change-copy <issue> --change <name> --source <path> --files N --bytes N
#                         # the change the item names, copied into its worktree at its start (`worktree.sh`)
#   state.sh record-resume <issue> --patch <path> --outcome applied|no-apply
#                         # what the start found when it applied the patch a bound-ended child left (issue #754);
#                         # `done` folds the `no-apply` outcome into the item's note
#   state.sh publish-refused <issue|-> --branch <name> [--sha <commit>] [--remote <commit>]
#                         # the remote refused this branch's push (issue #1027): the fact lands beside the item's
#                         # `merged` — the branch, the local head the push tried to publish and what the remote's
#                         # tracking ref names instead. `-` is the base, whose refusal is the run's rather than an
#                         # item's. Unique by branch: a second refusal of the same branch replaces its entry.
#   state.sh step <phase> --name <name> --status running|ok|fail|skip [--note TEXT]
#   state.sh done <issue> --result done|skipped|blocked|falsified|cut [--verdict V] [--change C] [--note TEXT]
#                         [--wall SECONDS] [--pi-exit N] [--rounds N] [--gate TALLY]
#                         [--gate-waived CLAUSE] [--gate-waived-suite TEST]
#     `--gate-waived` is the one clause a close over a red tally was waived with (issue #811): a `done` whose
#     `--gate` carries a nonzero `failures=` or `errors=` is refused without it, because the judgement then exists
#     only in a child's transcript and no report can count it.
#                         [--events FILE] [--closed yes|no] [--root-cause TEXT] [--red-test TEXT]
#                         [--decision-label LABEL] [--leftover PATH] [--label-failures <transition>…]
#                         [--stop-reason refused|unmergeable|bound|child-blocked|child-failed|outside-write|
#                                        uncommitted|unverified|unanswered|reviewer-wrote|contradicted]
#                         [--merged-branch B] [--merged-commits LIST] [--merged-evidence TEXT] [--merged-sha SHA]
#                         [--adopted yes]
#     `--adopted yes` is the one writer of an adoption saying so (issue #1064): the closure the run records when it
#     merges a finished branch an earlier attempt left instead of starting a child of its own. A record without it
#     carries `adopted: null`, so a state written before the field existed reads as an authored closure, and one
#     value that is not `yes` is refused rather than recorded as the fact.
#                         [--review-verdict off|PASS|NOTES|FAIL|round2-ended|cut-short|deadline|reviewer-wrote|outside-write|
#                                                  unanswered]
#                         [--review-input TEXT]   # the scale of what `LOOP_REVIEW_INPUT_MAX_BYTES` cut from the round
#                         [--review-restart TEXT] # the round a bound ended and the run restarted, and what the
#                                                 # restart was handed (issue #918)
#                         [--route-divergence TEXT]
#     `--route-divergence` is the difference between the two route sets a round carried (issue #977): the worker's
#     own `LOOP-ROUTE:` line and the reading set the reviewer derived with `check-rule-routes.sh --diff`. `run.sh`
#     composes the sentence (`loop_route_divergence` in `lib.sh`) and this verb records it; it is a fact for the
#     reader and gates nothing — an item whose two routes differ closes exactly as one whose two agree.
#   state.sh score-landings             # read the pipeline run each landing's own commit caused, once per landing
#   state.sh adoption-refused <issue> --reason TEXT
#                         # an admissible branch the tree, the base or the replay refused: the item's mechanism
#                         # `unmergeable` beside the pre-screen's exclusion, and no decision written for it
#   state.sh report
#   state.sh lock | unlock [--slot N]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/state-common.sh
source "$here/state-common.sh"
# shellcheck source=tools/loop/state-readers.sh
source "$here/state-readers.sh"
# shellcheck source=tools/loop/state-queue.sh
source "$here/state-queue.sh"
# shellcheck source=tools/loop/state-run.sh
source "$here/state-run.sh"
# shellcheck source=tools/loop/state-item.sh
source "$here/state-item.sh"

SLOT="${LOOP_SLOT:-1}"
slot_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --slot) [ $# -ge 2 ] || loop_die "--slot needs a number"; SLOT="${2:-}"; shift 2 ;;
    *) slot_args+=("$1"); shift ;;
  esac
done
set -- ${slot_args[@]+"${slot_args[@]}"}

case "$SLOT" in ''|*[!0-9]*|0) loop_die "--slot takes a number from 1, not '$SLOT'" ;; esac
need_jq
state_resolve
slots=$(loop_conf_value LOOP_SLOTS)
case "$slots" in ''|*[!0-9]*|0) slots=1 ;; esac
[ "$SLOT" -le "$slots" ] || loop_die "slot $SLOT is above LOOP_SLOTS=$slots — raise the key or use a slot it names"
cmd="${1:-}"; shift || true
case "$cmd" in
  init) cmd_init "$@" ;;
  show) cmd_show "$@" ;;
  get) cmd_get "$@" ;;
  next) cmd_next "$@" ;;
  tick) cmd_tick "$@" ;;
  queue) cmd_queue "$@" ;;
  prescreen-failed) cmd_prescreen_failed "$@" ;;
  start) cmd_start "$@" ;;
  record-change-copy) cmd_record_change_copy "$@" ;;
  record-resume) cmd_record_resume "$@" ;;
  publish-refused) cmd_publish_refused "$@" ;;
  step) cmd_step "$@" ;;
  done) cmd_done "$@" ;;
  landing-result) cmd_landing_result "$@" ;;
  adoption-refused) cmd_adoption_refused "$@" ;;
  rework-owed) cmd_rework_owed "$@" ;;
  rework-started) cmd_rework_started "$@" ;;
  score-landings) cmd_score_landings ;;
  set-base) cmd_set_base "$@" ;;
  base-red) cmd_base_red "$@" ;;
  base-red-step) cmd_base_red_step "$@" ;;
  base-red-attempt) cmd_base_red_attempt "$@" ;;
  roll-comment) cmd_roll_comment "$@" ;;
  base-red-used) cmd_base_red_used "$@" ;;
  projection) cmd_projection "$@" ;;
  stop) cmd_stop "$@" ;;
  hold) cmd_hold "$@" ;;
  report) cmd_report "$@" ;;
  lock) cmd_lock "$@" ;;
  unlock) cmd_unlock "$@" ;;
  ""|-h|--help) sed -n '2,32p' "$0" ;;
  *) loop_die "unknown command '$cmd'" ;;
esac
