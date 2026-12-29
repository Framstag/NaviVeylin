#!/usr/bin/env bash
# state-item.sh — the item's record (issue #1503), sourced by the entry: the start, the change it copies, the patch a
# bound-ended child left, the step boundaries, the closure, and the two refusals that are recorded beside an item.
#
# `done` is the file's centre of gravity and the reason the family exists: it is the record every other arm writes
# through, and a child that must change how a closure is recorded should read this file and not the run's.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/state-common.sh
source "$here/state-common.sh"
# shellcheck source=tools/loop/state-readers.sh
source "$here/state-readers.sh"
cmd_start() {
  require_state
  local issue="" change=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --change) need_value "$@"; change="${2:-}"; shift 2 ;;
      --*) loop_die "start: unknown argument $1" ;;
      *) [ -z "$issue" ] || loop_die "start: issue given twice"; issue="$1"; shift ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "start: usage: state.sh start <issue> --change <name>" ;; esac
  [ -n "$change" ] || loop_die "start: --change is required"
  # The item gets its own entry, holding its own step, its start and the handle of the process that holds it (issue
  # #1168). `.current` stays and is written beside it — it is the single-item run's own pointer and every reader today
  # reads it — but the record no longer *has* one item: an entry is keyed by its issue, so a second item's start adds a
  # row instead of overwriting the first, and the shape stops forbidding what the scheduler will need.
  patch_state '. as $root
    | ((.run.prescreen // {}) | if (.id // "") != "" then {id: .id, at: (.at // null)} else null end) as $boundary
    | .current = {issue:$i, change:$c, phase:"A", boundary:$boundary}
    | .live = ((.live // []) | map(select(.issue != $i)) + [{issue:$i, change:$c, step:"start", since:$at,
        lock:{owner:($root.run.startedAt // ""), pid:$pid}, boundary:$boundary}])
    | .steps += [{issue:$i, phase:"A", name:"start", status:"ok", note:"", at:$at}]' \
    --argjson i "$issue" --arg c "$change" --arg at "$(iso_utc "$(now_epoch)")" --argjson pid "$PPID"
  printf 'started #%s %s — phase A\n' "$issue" "$change"
}

# What the run copied into the item's worktree, recorded when the copy is taken (`worktree.sh start-item`) so the
# item carries the source it consumed and the clean command can report it after the item landed. It is keyed by the
# item and not hung on `.current`, because it is written before the item is started — the state's `start` names the
# item afterwards, and a record the copy itself made must survive that.
cmd_record_change_copy() {
  require_state
  local issue="" change="" source="" files="" bytes=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --change) need_value "$@"; change="${2:-}"; shift 2 ;;
      --source) need_value "$@"; source="${2:-}"; shift 2 ;;
      --files) need_value "$@"; files="${2:-}"; shift 2 ;;
      --bytes) need_value "$@"; bytes="${2:-}"; shift 2 ;;
      --*) loop_die "record-change-copy: unknown argument $1" ;;
      *) [ -z "$issue" ] || loop_die "record-change-copy: issue given twice"; issue="$1"; shift ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "record-change-copy: usage: state.sh record-change-copy <issue> --change <name> --source <path> --files N --bytes N" ;; esac
  [ -n "$change" ] || loop_die "record-change-copy: --change is required"
  case "$files" in ''|*[!0-9]*) files=0 ;; esac
  case "$bytes" in ''|*[!0-9]*) bytes=0 ;; esac
  patch_state '.changeCopies = ((.changeCopies // {}) | .[($i|tostring)] = {change:$c, source:$s, files:$f, bytes:$b, at:$at})' \
    --argjson i "$issue" --arg c "$change" --arg s "$source" --argjson f "$files" --argjson b "$bytes" \
    --arg at "$(iso_utc "$(now_epoch)")"
  printf 'change %s copied into the worktree for #%s (%s file(s), %s B) — source %s\n' \
    "$change" "$issue" "$files" "$bytes" "$source"
}

# What the start found when it applied the patch a child an earlier run ended at a bound left (issue #754). The loop
# commits nothing such a child did not claim, so the patch is the next attempt's input; this records the half the item
# would otherwise never say — that it began on that work, or that the patch no longer applies to the base and the item is
# therefore worked from the base. Measured 2026-11-08 on three kept patches that neither `git apply` nor `--3way` takes
# (items/791 exit 1, items/729 exit 1, items/16 exit 128): a non-apply that leaves no sentence is a resume a reader
# cannot tell from a run that never looked, and the work it could not use is the 7728 lines of #791's patch.
#
# It is keyed by the item and not hung on `.current`, because it is written before the run's `start` names the item — the
# same reason `changeCopies` is. The note is `done`'s to write: it reads this outcome there, so every arm that records an
# item — closed, blocked, cut — carries the sentence without repeating it.
cmd_record_resume() {
  require_state
  local issue="" patch="" outcome="" detail=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --patch) need_value "$@"; patch="${2:-}"; shift 2 ;;
      --outcome) need_value "$@"; outcome="${2:-}"; shift 2 ;;
      --detail) need_value "$@"; detail="${2:-}"; shift 2 ;;
      --*) loop_die "record-resume: unknown argument $1" ;;
      *) [ -z "$issue" ] || loop_die "record-resume: issue given twice"; issue="$1"; shift ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "record-resume: usage: state.sh record-resume <issue> --patch <path> --outcome applied|no-apply" ;; esac
  [ -n "$patch" ] || loop_die "record-resume: --patch is required"
  case "$outcome" in
    applied)
      detail="${detail:-the item starts on the work a child an earlier run ended at a bound left, applied from $patch}" ;;
    no-apply)
      detail="${detail:-the work a child an earlier run ended at a bound left in $patch does not apply to this base, so the item was worked from the base}" ;;
    *) loop_die "record-resume: --outcome must be applied or no-apply" ;;
  esac
  patch_state '.resumes = ((.resumes // {}) | .[($i|tostring)] = {patch:$p, outcome:$o, detail:$d, at:$at})' \
    --argjson i "$issue" --arg p "$patch" --arg o "$outcome" --arg d "$detail" \
    --arg at "$(iso_utc "$(now_epoch)")"
  printf 'resume: #%s — the kept patch %s %s\n' "$issue" "$patch" "$outcome"
}

# The remote refused a publish (issue #1027). `push_branch` is the loop's only push and it runs after the item is
# merged, released and recorded, so the fact cannot ride on `done`: the push's own status is the only witness, and
# this is the write that puts it where a reader comparing a closure's sha with the remote needs it — beside
# `merged.sha` for an item's branch, on the run for the base's. A refusal was emitted to stderr and dropped, so the
# run closed items on heads no remote carried (`! [rejected] fix/issue-1006-… (non-fast-forward)`).
cmd_publish_refused() {
  require_state
  local issue="" branch="" sha="" remote=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --branch) need_value "$@"; branch="${2:-}"; shift 2 ;;
      --sha) need_value "$@"; sha="${2:-}"; shift 2 ;;
      --remote) need_value "$@"; remote="${2:-}"; shift 2 ;;
      --*) loop_die "publish-refused: unknown argument $1" ;;
      *) [ -z "$issue" ] || loop_die "publish-refused: issue given twice"; issue="$1"; shift ;;
    esac
  done
  [ -n "$branch" ] || loop_die "publish-refused: usage: state.sh publish-refused <issue|-> --branch <name> [--sha <commit>] [--remote <commit>]"
  case "$issue" in
    -) issue="" ;;
    ''|*[!0-9]*) loop_die "publish-refused: <issue> is a number or -" ;;
  esac
  if [ -n "$issue" ] &&
    [ "$(jq -r --argjson i "$issue" '[(.items // [])[] | select(.issue == $i)] | length' "$STATE_FILE")" = 0 ]; then
    loop_refuse "publish-refused: the record carries no item #$issue, so there is no landing to write the refusal beside"
  fi
  patch_state '
    ({branch:$b,
      sha:(if $s == "" then null else $s end),
      remote:(if $r == "" then null else $r end),
      at:$at}) as $e
    | if $i == 0 then
        .run.publishRefused = (((.run.publishRefused // []) | map(select(.branch != $b))) + [$e])
      else
        .items = [(.items // [])[]
                  | if .issue == $i then
                      .publishRefused = (((.publishRefused // []) | map(select(.branch != $b))) + [$e])
                    else . end]
      end
  ' --argjson i "${issue:-0}" --arg b "$branch" --arg s "$sha" --arg r "$remote" \
    --arg at "$(iso_utc "$(now_epoch)")"
  printf 'publish refused: %s%s — local %s, remote %s\n' \
    "$branch" "${issue:+ (#$issue)}" "${sha:-unresolved}" "${remote:-nothing}"
}

# The base the run recorded is the commit every item descends from. A finished attempt merged onto it (issue
# #176) advances it by that merge's own commits, so the run records the new commit rather than refusing its
# own action as a stale base the next `start-item` would see. What the commit has to be is a commit the base
# *branch* carries: the closure that follows a merge is recorded against this base, so a commit the branch does
# not have would record `status/fixed-by` against a tree that never carried the fix — which is how the absorbed
# merge of issue #302 was recorded as an advance (the run re-read the unchanged base and `set-base` took it).
cmd_step() {
  require_state
  [ $# -gt 0 ] || loop_die "step: usage: state.sh step <phase> --name <name> --status running|ok|fail|skip [--note TEXT]"
  local phase="$1"; shift
  local name="" status="ok" note=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --name) need_value "$@"; name="${2:-}"; shift 2 ;;
      --status) need_value "$@"; status="${2:-}"; shift 2 ;;
      --note) need_value "$@"; note="${2:-}"; shift 2 ;;
      *) loop_die "step: unknown argument $1" ;;
    esac
  done
  case "$phase" in prescreen|A|B|C|D|E|F) ;; *) loop_die "step: phase must be prescreen|A|B|C|D|E|F" ;; esac
  [ -n "$name" ] || loop_die "step: --name is required"
  case "$status" in running|ok|fail|skip) ;; *) loop_die "step: --status must be running|ok|fail|skip" ;; esac
  patch_state '. as $root
    | .current = ((.current // {}) | .phase = $p)
    | .live = ((.live // []) | map(if .issue == ($root.current.issue // 0) then .step = $p | .since = $at else . end))
    | .steps += [{issue:(.current.issue // 0), phase:$p, name:$n, status:$s, note:$note, at:$at}]' \
    --arg p "$phase" --arg n "$name" --arg s "$status" --arg note "$note" --arg at "$(iso_utc "$(now_epoch)")"
  printf 'phase %s/%s: %s\n' "$phase" "$name" "$status"
}

cmd_done() {
  require_state
  local issue="" result="" verdict="" change="" note="" wall="" pi_exit="" rounds="" gate="" landing_state="" landing_request="" landing_check="" landing_branch="" gate_waived="" gate_waived_suite="" gate_attribution="" closed="" root_cause="" red_test="" decision_label="" leftover="" label_failures="" merged_branch="" merged_commits="" merged_evidence="" merged_sha="" adopted="" merge_refused_branch="" events="" stop_reason="" review_verdict="" review_input="" review_restart="" route_divergence="" bound_key="" bound_value="" round_bound="" round_bound_key="" round_bound_value="" cut_gate="" cut_gate_result=""
  # A landing that was refused names its branch and the paths its refusal read (issue #883), read as the array the
  # report counts: the branch alone is the shape of a refusal that named no path (a base that moved, a branch this
  # tree does not hold), and no path is accepted without it.
  local -a merge_refused_paths=()
  local refused_path
  while [ $# -gt 0 ]; do
    case "$1" in
      --result) need_value "$@"; result="${2:-}"; shift 2 ;;
      --verdict) need_value "$@"; verdict="${2:-}"; shift 2 ;;
      --change) need_value "$@"; change="${2:-}"; shift 2 ;;
      --note) need_value "$@"; note="${2:-}"; shift 2 ;;
      --wall) need_value "$@"; wall="${2:-}"; shift 2 ;;
      --pi-exit) need_value "$@"; pi_exit="${2:-}"; shift 2 ;;
      --rounds) need_value "$@"; rounds="${2:-}"; shift 2 ;;
      --review-verdict) need_value "$@"; review_verdict="${2:-}"; shift 2 ;;
      --review-input) need_value "$@"; review_input="${2:-}"; shift 2 ;;
      --review-restart) need_value "$@"; review_restart="${2:-}"; shift 2 ;;
      --route-divergence) need_value "$@"; route_divergence="${2:-}"; shift 2 ;;
      --gate) need_value "$@"; gate="${2:-}"; shift 2 ;;
      --gate-waived) need_value "$@"; gate_waived="${2:-}"; shift 2 ;;
      --gate-waived-suite) need_value "$@"; gate_waived_suite="${2:-}"; shift 2 ;;
      --gate-attribution) need_value "$@"; gate_attribution="${2:-}"; shift 2 ;;
      --events) need_value "$@"; events="${2:-}"; shift 2 ;;
      --closed) need_value "$@"; closed="${2:-}"; shift 2 ;;
      --root-cause) need_value "$@"; root_cause="${2:-}"; shift 2 ;;
      --red-test) need_value "$@"; red_test="${2:-}"; shift 2 ;;
      --decision-label) need_value "$@"; decision_label="${2:-}"; shift 2 ;;
      --leftover) need_value "$@"; leftover="${2:-}"; shift 2 ;;
      # The gate that ran on the work a cut kept, and the result that gate gave (issue #885): recorded beside the cut
      # so the next run resumes onto a measured tree. A result is `passed`, `failed` or `bound`, and neither field is
      # written by any arm that ran no gate, which is what the record's own null says.
      --cut-gate) need_value "$@"; cut_gate="${2:-}"; shift 2 ;;
      --cut-gate-result) need_value "$@"; cut_gate_result="${2:-}"; shift 2 ;;
      --label-failures) need_value "$@"; label_failures="${2:-}"; shift 2 ;;
      --stop-reason) need_value "$@"; stop_reason="${2:-}"; shift 2 ;;
      # The bound the class was cut at, and the one that ended a review round (issue #923): the class says a bound
      # stopped the item and the key says which one. A round the run ended carries both — the class and its key, as the
      # item's own child does (the run's item #898) — and the round's field names the round it happened in beside them.
      --bound-key) need_value "$@"; bound_key="${2:-}"; shift 2 ;;
      --bound-value) need_value "$@"; bound_value="${2:-}"; shift 2 ;;
      --round-bound) need_value "$@"; round_bound="${2:-}"; shift 2 ;;
      --round-bound-key) need_value "$@"; round_bound_key="${2:-}"; shift 2 ;;
      --round-bound-value) need_value "$@"; round_bound_value="${2:-}"; shift 2 ;;
      --merged-branch) need_value "$@"; merged_branch="${2:-}"; shift 2 ;;
      --merged-commits) need_value "$@"; merged_commits="${2:-}"; shift 2 ;;
      --merged-evidence) need_value "$@"; merged_evidence="${2:-}"; shift 2 ;;
      --merged-sha) need_value "$@"; merged_sha="${2:-}"; shift 2 ;;
      --adopted) need_value "$@"; adopted="${2:-}"; shift 2 ;;
      # What a refused landing named (issue #883): the branch the merge could not take, and each path the refusal
      # read as one `git status --porcelain` line — leading space included, exactly as `worktree.sh` printed it
      # after its `onto the base:`. The report prints the action from this record, so it no longer parses the
      # branch and the paths back out of the block's note.
      --merge-refused-branch) need_value "$@"; merge_refused_branch="${2:-}"; shift 2 ;;
      # The landing a pending required check left (issue #1500): the state word, the request's number and the check's
      # name. Three fields and not prose, because the boundary's re-read selects on them (#1486, #1488, #1489) and a
      # sentence in the note would have to be parsed back out.
      --landing-state) need_value "$@"; landing_state="${2:-}"; shift 2 ;;
      --landing-request) need_value "$@"; landing_request="${2:-}"; shift 2 ;;
      --landing-check) need_value "$@"; landing_check="${2:-}"; shift 2 ;;
      --landing-branch) need_value "$@"; landing_branch="${2:-}"; shift 2 ;;
      --merge-refused-path) need_value "$@"; merge_refused_paths[${#merge_refused_paths[@]}]="${2:-}"; shift 2 ;;
      --*) loop_die "done: unknown argument $1" ;;
      *) [ -z "$issue" ] || loop_die "done: issue given twice"; issue="$1"; shift ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "done: usage: state.sh done <issue> --result done|skipped|blocked|falsified" ;; esac
  # `cut` is the fifth result, and it is not a shade of `blocked` (issue #785): a round the run's own bound ended
  # — the item's wall clock, the child's role's turns, or the run's deadline — is a phase a later run resumes,
  # not a finding about the item, so it carries no decision label, is not escalated and is not counted by the
  # two-blocked streak a run stops on. Measured 2026-11-05: #780's tail wrote `LOOP-VERDICT: closed`, its gate was
  # `tests=460 failures=0`, its change was archived, and review round 1 was cut at the turn bound — the item was
  # recorded `blocked` and escalated, as #783, #767 and #763 were the same day.
  case "$result" in done|skipped|blocked|falsified|cut) ;; *) loop_die "done: --result must be done|skipped|blocked|falsified|cut" ;; esac
  # The mechanism a block stopped on is a closed vocabulary, not a second place to write prose (issue #280: a
  # refusing review round and a base that would not take the branch both reached the record as the one word
  # `blocked`, so 198.8 M of refusing rounds could only be told from one 22.9 M merge refusal by reading the note).
  # `bound` is the third value (issues #786, #790): the run ended a child of the item at a bound it enforces — the
  # child's role's turns, the child clock or the run's own deadline — which is work the next run resumes and not a
  # finding about the item. Such an item is recorded `cut`, and so is one whose class is a fault of the run's own
  # child, so a cut carries `bound` or one of `child-failed`, `uncommitted` and `unverified` (issue #961), and the
  # spend a mechanism is totalled by is the same field on either result.
  # The rest of the vocabulary is one class per arm that blocks (issue #865): `stopReason` was `null` on 108 of the
  # archive's 127 blocked items, so the report's `stop` column printed `-` for 85 % of them and the count the report
  # exists for — the items a bound ended — read 6 of 127. `refused` is a review round that refused the change (the
  # pre-gate round, the last round at the cap, and a red gate a close records no waiver over); `child-blocked` is a
  # child whose own answer is `LOOP-VERDICT: blocked`; `child-failed` is a child of the item that exited non-zero
  # short of a bound, or a phase that answered nothing; `outside-write` is a child that changed the project's own
  # tree; `reviewer-wrote` is a round discarded because the item's own tree changed under its reviewer; `unanswered`
  # is a round whose answer never arrived twice; `uncommitted` is a report whose claim the tree does not show — no
  # commit, no archived change; `unverified` is a gate result the report claims and the tally does not hold, or a
  # cited result with no evidence carried; and `contradicted` is a falsification whose unchanged tree had moved by
  # the end of its review. `resumable` is the fifth cut class (issue #1759): the bound ended the item and the
  # branch it left is `interrupted` — the run's own `Loop-Interrupted:` commit carries the work — so the
  # successor continues on that branch rather than re-cutting from the base. It is a cut class like `bound` and
  # not a finding about the item, and the result is unchanged by it. A refused start names its own shapes
  # (issue #1555): `branch-carries-work`, `base-moved` and `gate-red`, with `refused` for a shape it does not know.
  # An empty value stays accepted: a state a tree wrote before the field existed, and a
  # caller that is not the run, are records this writer does not rewrite.
  case "$stop_reason" in
    ""|refused|unmergeable|bound|resumable|child-blocked|child-failed|outside-write|uncommitted|unverified|unanswered|reviewer-wrote|contradicted|branch-carries-work|base-moved|gate-red) ;;
    *) loop_die "done: --stop-reason must name a block's class — refused, unmergeable, bound, resumable, child-blocked, child-failed, outside-write, uncommitted, unverified, unanswered, reviewer-wrote or contradicted, branch-carries-work, base-moved or gate-red" ;;
  esac
  # A mechanism on anything but a block would double-count the item as two kinds of stop, so it is refused too —
  # except the run-fault classes a `cut` carries: `bound` is the same fact one result over (issue #790), and
  # `child-failed`, `uncommitted` and `unverified` name the run's own child's fault rather than a finding about the
  # item (issue #961), which is what the arm above reads to end an attempt as a cut instead of escalating it.
  # `resumable` is the same shape one state further on (issue #1759): the bound is the run's and the branch it left
  # is work, so it is a cut class too — and a `done` still carries no bound of any name, which is the refusal this
  # case exists for. A cut
  # carrying one of the classes that *do* name a finding about the item would say two contradictory things in two
  # fields, so that pair is refused here and the arms cannot drift into one another.
  case "$result:$stop_reason" in
    *:|blocked:*|cut:bound|cut:resumable|cut:child-failed|cut:uncommitted|cut:unverified) ;;
    cut:*) loop_die "done: a cut carries the run-fault class that ended it — bound, resumable, child-failed, uncommitted or unverified — and $stop_reason names a finding about the item, which only a block records" ;;
    *) loop_die "done: --stop-reason belongs to a blocked item, or to a cut one recorded bound or resumable, and this one is $result" ;;
  esac
  # Which bound a mechanism names is a figure beside a class and never on its own (issue #923): the key and the value
  # are `loop.conf`'s own, so they are accepted only beside `bound`, and accepted together — a figure with no key is
  # unreadable at the report and a key with no figure is the class twice. The round a bound ended is the other field —
  # `roundBound`, which names the round beside the class the item carries (the run's items #898 and #923) — and its key and value
  # have the same two rules.
  case "${bound_key}${bound_value}" in
    "") ;;
    *)
      [ "$stop_reason" = bound ] || loop_die "done: --bound-key and --bound-value name the bound a `bound` class was cut at, and this item records ${stop_reason:-no mechanism}"
      [ -n "$bound_key" ] && [ -n "$bound_value" ] || loop_die "done: --bound-key and --bound-value are one figure and are given together"
      case "$bound_key" in
        LOOP_*) ;;
        *) loop_die "done: --bound-key names a key loop.conf records (LOOP_…), and this one is $bound_key" ;;
      esac
      case "$bound_value" in
        *[!0-9]*) loop_die "done: --bound-value is the figure the key holds, and this one is $bound_value" ;;
      esac ;;
  esac
  case "${round_bound}${round_bound_key}${round_bound_value}" in
    "") ;;
    *)
      [ -n "$round_bound" ] && [ -n "$round_bound_key" ] && [ -n "$round_bound_value" ] ||
        loop_die "done: --round-bound names the round a bound ended, with --round-bound-key and --round-bound-value beside it"
      # No `--stop-reason` is required beside it, and none is refused either: `roundBound` names the round a bound
      # ended and the class names the bound, so a cut the run wrote carries both (the run's item #898) and a caller that writes
      # the round alone is a record this writer keeps — the two fields are recorded, and neither is derived here.
      case "$round_bound_key" in
        LOOP_*) ;;
        *) loop_die "done: --round-bound-key names a key loop.conf records (LOOP_…), and this one is $round_bound_key" ;;
      esac
      case "$round_bound_value" in
        *[!0-9]*) loop_die "done: --round-bound-value is the figure the key holds, and this one is $round_bound_value" ;;
      esac ;;
  esac
  # A landing's own commit is what attaches it to the pipeline run it caused (issue #709): the field is a commit or
  # nothing, so a value that is not one is refused here rather than stored — the score would otherwise read the
  # runs of a commit nobody landed, and the report would print that as the landing's verdict. 7 is git's shortest
  # abbreviation and 40 the length of a SHA-1, and both are accepted because a state written by hand is still
  # readable; what the run passes is the full commit its merge made.
  if [ -n "$merged_sha" ]; then
    case "$merged_sha" in
      *[!0-9a-f]*) loop_die "done: --merged-sha must be a commit (7-40 lowercase hex characters)" ;;
    esac
    [ "${#merged_sha}" -ge 7 ] && [ "${#merged_sha}" -le 40 ] ||
      loop_die "done: --merged-sha must be a commit (7-40 lowercase hex characters)"
  fi
  # The refusal of a landing is the record the report prints instead of the note's prose (issue #883): measured on
  # the run of 2026-11-11T20:36:10Z, the branch and the paths of item #859's refusal were read back out of the note
  # — a sentence this writer composes — so a note that read differently, or a report that read a different note,
  # printed a different landing. The two halves are one fact: a path with no branch names a refusal nothing
  # identifies, and the branch belongs to `unmergeable` alone, because a landing that happened is `merged`. A path is
  # one porcelain line, so a line break in one would split the clause the report composes out of the array.
  if [ ${#merge_refused_paths[@]} -gt 0 ] && [ -z "$merge_refused_branch" ]; then
    loop_die "done: --merge-refused-path is one path a refused landing named, and the refusal's branch is given beside it with --merge-refused-branch"
  fi
  if [ -n "$merge_refused_branch" ] && [ "$stop_reason" != unmergeable ]; then
    loop_die "done: --merge-refused-branch names the branch a refused landing could not merge, and this item records ${stop_reason:-no mechanism}"
  fi
  local refused_path
  for refused_path in ${merge_refused_paths[@]+"${merge_refused_paths[@]}"}; do
    case "$refused_path" in
      *$'\n'*|*$'\r'*) loop_die "done: --merge-refused-path is one line of a refusal, and this one carries a line break" ;;
    esac
  done
  # The verdict of the round the item's review loop ended on — the fact the round *count* cannot express (issue #247):
  # `reviewRounds` is the round **attempted** (`run.sh:1680` sets it before the reviewer runs), so an item whose
  # round 1 refused and then blocked records `1` exactly as one whose round 1 passed. `run.sh` already decides these
  # values; recording them here is what lets a report tell a pass from a refusal from a round that ended without a
  # verdict. The vocabulary is that script's, so a value this list does not hold is a programming fault, not data.
  # `unanswered` is the round before the gate whose answer never arrived, twice (issue #953): the round refused nothing
  # and the gate child decided the item, so the record keeps the round's own shape rather than a refusal nobody made.
  case "$review_verdict" in
    ""|off|PASS|NOTES|FAIL|round2-ended|cut-short|deadline|reviewer-wrote|outside-write|unanswered) ;;
    *) loop_die "done: --review-verdict must be off|PASS|NOTES|FAIL|round2-ended|cut-short|deadline|reviewer-wrote|outside-write|unanswered" ;;
  esac
  # The scale of what the round%ss input bound cut (issue #924): a sentence `run.sh` composes from the three parts it
  # measured (`bound_review_inputs`), recorded here so `report.sh` can print it beside the item. It is that script%ss
  # figure and not a second derivation, so nothing is checked beyond its shape — one line, the fields separated by
  # ` · `. A round with nothing over the cap records nothing, which is a fact and not a missing field.
  case "$review_input" in
    *$'\n'*|*$'\r'*) loop_die "done: --review-input is one line" ;;
  esac
  # The divergence of the two routes a round carried (issue #977): `lib.sh`'s `loop_route_divergence` composes it as one
  # line naming both sides, so the shape checked here is that line's — one line, nothing else. A round whose two sets
  # agreed, or that named no route on either side, records nothing: a field written as `0` would read as a comparison
  # somebody made.
  case "$route_divergence" in
    *$'\n'*|*$'\r'*) loop_die "done: --route-divergence is one line" ;;
  esac
  # What a round the run%ss own bound ended was restarted with (issue #918): the round, the bound that ended it and the
  # file the cut round had written, in one line `run.sh` composes (`review_restart_note`). It is recorded because a
  # round that answered after a restart must not read in the record as a round that answered first time; a run whose
  # rounds were never cut records nothing, which is a fact and not a missing field.
  case "$review_restart" in
    *$'\n'*|*$'\r'*) loop_die "done: --review-restart is one line" ;;
  esac
  # Whether this closure was an adoption is a fact only the writer that landed it can say (issue #1064), so it is a
  # flag with one value rather than a sentence in the note: `yes` is the adoption, no flag is a closure this run's own
  # child worked, and anything else is a usage error settled here, before `patch_state` writes anything.
  case "$adopted" in
    ""|yes) ;;
    *) loop_die "done: --adopted must be yes" ;;
  esac
  # Which tree fails the case the tally named is the other half of a red gate's record (issue #853): `delta` a case that
  # fails again when it is run once more, `flaked` one that passes on that second look (issue #861), `base` a case that
  # also fails at the base commit, `unattributable` a red the run could not answer. It is a closed vocabulary rather
  # than a second place to write prose, and it belongs to a tally that did not pass — a green one has nothing to
  # attribute. It is settled here, before the two checks below that read it.
  case "$gate_attribution" in
    ""|delta|flaked|base|unattributable) ;;
    *) loop_die "done: --gate-attribution must be delta|flaked|base|unattributable" ;;
  esac
  if [ -n "$gate_attribution" ]; then
    [ -n "$gate" ] || loop_die "done: --gate-attribution is an answer about a tally, and no --gate was given"
    [ "$(gate_tally_state "$gate")" != green ] ||
      loop_die "done: --gate-attribution was given for a gate that passed ($gate) — there is nothing to attribute"
  fi
  # A close over a red gate is a judgement, and this is where it is recorded (issue #811). Measured 2026-11-06: 3 of
  # the 7 items that run closed carry `errors=1` / `failures=1` beside `verdict: closed`, each waived in prose inside
  # its closing child's transcript — "file untouched by this diff", "green in the automotive run" — so the same flake
  # was diagnosed twice in one run and counted zero times, and a waived red printed the same `closed` a green gate
  # does. The clause is the close's own fact: it is refused on a block or a cut, whose answer is their decision, and
  # beside a tally that passed, where there is nothing to waive. `unknown` — the shapes that measured no test — takes
  # a waiver and does not require one, because the tally carries no count to read red out of.
  if [ -n "$gate_waived_suite" ] && [ -z "$gate_waived" ]; then
    loop_die "done: --gate-waived-suite names the suite a waiver's clause names; give --gate-waived beside it"
  fi
  if [ -n "$gate_waived" ]; then
    [ "$result" = done ] || loop_die "done: --gate-waived belongs to an item that closed, and this one is $result"
    [ -n "$gate" ] || loop_die "done: --gate-waived is a judgement about a tally, and no --gate was given"
    [ "$(gate_tally_state "$gate")" != green ] ||
      loop_die "done: --gate-waived was given for a gate that passed ($gate) — there is nothing to waive"
  # …and the one answer that needs no waiver (issue #861): a case that passes when it is run once more in the item's
  # own worktree is not the delta's red, so `flaked` stands where a clause would and the close carries no clause.
  elif [ "$result" = done ] && [ "$(gate_tally_state "$gate")" = red ] && [ "$gate_attribution" != flaked ]; then
    loop_die "done: the gate is red ($gate) and the close records no waiver — --gate-waived names the one clause it closed over, or --gate-attribution flaked names the red the second look did not reproduce"
  fi
  [ -n "$verdict" ] || verdict=$(if [ "$result" = done ]; then printf 'closed'; elif [ "$result" = cut ]; then printf 'cut'; else printf 'unspecified'; fi)
  # A verdict of `closed` that tells the tracker to close the item owes the commit the closure rests on (issue #1655).
  # Measured 2026-12-25: slot 2 recorded #1655 as `result: done, verdict: closed` with `closed: null` and no commit of
  # any kind while the tracker still read OPEN — a closure no reader can check, the mirror of #1670's, which claimed a
  # merge the base did not hold. The refusal is on the shape that names the tracker (`--closed yes`); a run told not to
  # close (`--closed skipped`) leaves the tracker's answer unsaid by design and owes no commit here.
  if [ "$verdict" = closed ] && [ "$closed" = yes ] && [ -z "$merged_sha" ]; then
    loop_die "done: an item closed on the tracker names the commit the closure rests on — --merged-sha <commit>; a verdict of closed with no commit is a claim no reader can check"
  fi
  # The class travels from the pre-screen into the record, so the report can rank without re-reading
  # the tracker; an item with no queue entry (a resumed run) falls back to the empty string.
  # `--decision-label` is the label the run's escalation *wrote* on the item — not the verdict the worker
  # chose, which is a different fact: a skip verdict of `needs-diagnosis` and a blocked item both end as
  # the decision label. The report names the decisions an item was left with from this field (issue #177).
  # `--label-failures` is the other half of that fact: the label transitions the tracker refused, so the item is
  # recorded as one whose state there is stale rather than as one the run escalated (issue #279).
  # `--stop-reason` is the mechanism a block stopped on, recorded so a mechanism's spend is totalled from the
  # state instead of from the note's prose; it is the blocked attempt's own fact, so a second account of the same
  # item joins only its note and never rewrites it. `--leftover` is the patch a child the run ended left its work
  # in: the transcript names it, and the state keeps it too, so the report can point a caller at the work without
  # a reader having to find the item's transcript first (issue #674).
  # The files the patch a run ended its child in carries (issue #809): the path said where the work is and not how
  # much of it, so a cap-ended item's kept work sat in its directory and in no figure the report could print. The
  # count is read from the file the caller names rather than passed in beside it, because the patch itself is the only
  # account of what it holds; a path that does not resolve records nothing, since `0 files` would read as a patch that
  # was measured and was empty.
  local leftover_files=""
  if [ -n "$leftover" ] && [ -r "$leftover" ]; then
    leftover_files=$(grep -c '^+++ ' "$leftover" 2>/dev/null)
    case "$leftover_files" in ''|*[!0-9]*) leftover_files="" ;; esac
  fi
  local class parent usage
  # The resume the start found (issue #754): the patch a bound-ended child left, and whether it applied. `done` is where
  # it joins the item's note, because the start runs before the run knows which arm will record the item and every one of
  # those arms writes its own prose. The sentence is prepended, so a note that already names the arm keeps its own words
  # after it.
  local resume_note
  resume_note=$(jq -r --argjson i "$issue" '
    ([(.items[] | select(.issue == $i))] | length) as $n
    | (.resumes[($i|tostring)] // {})
    | if $n == 0 then (.detail // "") else "" end' "$STATE_FILE" 2>/dev/null || true)
  [ -z "${resume_note:-}" ] || note="${resume_note}${note:+ · $note}"
  class=$(jq -r --argjson i "$issue" '[.queue[], .excluded[]] | map(select(.issue == $i)) | (.[0].class // "")' "$STATE_FILE")
  # The epic the item belongs to is read where its class is read and from the same record (issue #920): the screen
  # wrote the tracker's parent link beside the class, so an item is in the queue while it is still eligible and in the
  # exclusions when the tracker moved underneath it. A state written before the field existed, an item the screen read
  # with no parent, and a value that is not a number all record `null` — which is what the report reads as "this item
  # belongs to no epic of this run" rather than as an epic of its own.
  parent=$(jq -r --argjson i "$issue" '[.queue[], .excluded[]] | map(select(.issue == $i)) | (.[0].parent // "") | tostring' "$STATE_FILE" 2>/dev/null || true)
  case "$parent" in ''|*[!0-9]*) parent="" ;; esac
  # The refused landing as one value (issue #883): `null` when there is none, so a state whose item was never refused
  # carries the field as null and a state written before it existed carries no key at all — the same two shapes the
  # report tells apart for `gateWaived`, `gateAttribution` and `streamRotation`.
  local merge_refused="null"
  if [ -n "$merge_refused_branch" ]; then
    merge_refused=$(printf '%s\n' ${merge_refused_paths[@]+"${merge_refused_paths[@]}"} |
      jq -Rsc --arg b "$merge_refused_branch" '{branch:$b, paths:(split("\n") | map(select(length > 0)))}') ||
      loop_die "done: --merge-refused-branch could not be recorded"
  fi
  # The landing a still-running required check left (issue #1500) is one value with three parts, `null` when the
  # item was landed or blocked: `request-open` says the request is the forge's to take, and the check is why it has not.
  # A state word beside no request is refused — the record would name a landing nothing can be read from.
  local landing="null"
  if [ -n "$landing_state" ]; then
    case "$landing_state" in
      request-open) ;;
      *) loop_die "done: --landing-state must be request-open, and this one is $landing_state" ;;
    esac
    case "$landing_request" in ''|*[!0-9]*) loop_die "done: --landing-state request-open needs --landing-request <number>" ;; esac
    landing=$(jq -cn --arg s "$landing_state" --argjson n "$landing_request" --arg c "$landing_check" \
      --arg b "$landing_branch" \
      '{state:$s, request:$n, check:(if $c == "" then null else $c end),
        branch:(if $b == "" then null else $b end)}') ||
      loop_die "done: the pending landing could not be recorded"
  fi
  # What the item spent is read from the event stream its children wrote, and recorded beside the wall time so
  # the report has one source. The sums are the item's — every child of it appended to the same file — and a
  # figure nothing reported stays null, which the report prints as `-` (issue #211).
  usage=$(child_usage_json "$events")
  patch_state '
    # One item keeps one record (#284): the run records an item a second time when it finds that item own work
    # still in the worktree, and a second entry counted one item twice in every figure the report derives from
    # `.items` — the budget left and the four tallies — and made `next` read one block as two consecutive ones.
    # A second account therefore joins the record the item already has: its note is added and the escalation
    # label it earned is written, and nothing the first record established (its result, its metrics, its change)
    # is replaced by an account that arrived later.
    .items = (
      if ([.items[] | select(.issue == $i)] | length) == 0 then
        .items + [{issue:$i, class:$c, result:$r, verdict:$v, change:$change,
                  parent:(if $p == "" then null else ($p | tonumber) end),
                  note:$note, leftover:(if $lo == "" then null else $lo end), at:$at,
                  leftoverFiles:(if $lof == "" then null else ($lof | tonumber) end),
                  cutGate:(if $cg == "" then null
                          else {result:(if $cgr == "" then null else $cgr end), log:$cg} end),
                  stopReason:(if $sr == "" then null else $sr end),
                  boundKey:(if $bk == "" then null else $bk end),
                  boundValue:(if $bv == "" then null else ($bv | tonumber) end),
                  escalatedLabel:$dl, labelFailures:($lf | split(" ") | map(select(length > 0))),
                  merged:{branch:$mb, commits:$mc, evidence:$me,
                          sha:(if $ms == "" then null else $ms end)},
                  # The adoption the merge records (issue #1064): `true` for a branch an earlier attempt left and this
                  # run landed, null for a closure a child of this run worked. The word `adopted` sits in the note of
                  # every such closure, but a note is a sentence a second account appends to, so no reader can tell
                  # the fact from the prose — this key is the fact.
                  adopted:(if $adopted == "" then null else true end),
                  mergeRefused:$mr,
                  landed:$ld,
                  metrics:{wallSeconds:$wall, piExit:$piExit, reviewRounds:$rounds,
                           reviewVerdict:(if $rv == "" then null else $rv end),
                           reviewInput:(if $ri == "" then null else $ri end),
                           reviewRestart:(if $rr == "" then null else $rr end),
                           # The difference between the two route sets the round carried (issue #977), as `lib.sh`
                           # composed it. Null is the ordinary case: the two agreed, or neither side named a route.
                           routeDivergence:(if $rdx == "" then null else $rdx end),
                           roundBound:(if $rbk == "" then null
                                       else {round:(if $rb == "" then null else $rb end),
                                             key:$rbk, value:($rbv | tonumber)} end),
                           gate:$gate,
                           gateWaived:(if $gw == "" then null else $gw end),
                           gateWaivedSuite:(if $gws == "" then null else $gws end),
                           gateAttribution:(if $ga == "" then null else $ga end),
                           gateRepeat:$usage.gateRepeat,
                           closed:$closed, rootCause:$rc, redTest:$rt,
                           tools:$usage.tools, calls:$usage.calls, turns:$usage.turns,
                           reads:$usage.reads, dupReads:$usage.dupReads, dupChars:$usage.dupChars,
                           readChars:$usage.readChars, readFiles:$usage.readFiles,
                           withheld:$usage.withheld,
                           repeatReads:$usage.repeatReads,
                           tokens:$usage.tokens, cost:$usage.cost,
                           context:$usage.context,
                           phases:$usage.phases, roles:$usage.roles, roleModels:$usage.roleModels,
                           afterGate:$usage.afterGate, streamRotation:$usage.streamRotation}}]
      else
        .items | map(if .issue == $i then
          .note = (if $note == "" then .note elif .note == "" then $note else .note + " · " + $note end)
          | .leftover = (if $lo == "" then .leftover else $lo end)
          | .leftoverFiles = (if $lof == "" then .leftoverFiles else ($lof | tonumber) end)
          | .cutGate = (if $cg == "" then .cutGate
                       else {result:(if $cgr == "" then null else $cgr end), log:$cg} end)
          | .adopted = (if $adopted == "" then .adopted else true end)
          | .landed = (if $ld == null then .landed else $ld end)
          | .metrics.routeDivergence = (if $rdx == "" then (.metrics.routeDivergence // null) else $rdx end)
          | .escalatedLabel = (if $dl == "" then .escalatedLabel else $dl end)
          | .labelFailures = (((.labelFailures // []) + ($lf | split(" ") | map(select(length > 0)))) | unique)
        else . end)
      end)
    | .queue = [.queue[] | select(.issue != $i)]
    | (if $mb == "" then . else .excluded = [.excluded[] | select(.issue != $i)] end)
    | (if .current != null and .current.issue == $i then .current = null else . end)
    | .live = ((.live // []) | map(if .issue == $i then del(.lock) | .ended = $at else . end))
  ' --argjson i "$issue" --arg c "$class" --arg r "$result" --arg v "$verdict" --arg change "$change" \
    --arg p "$parent" \
    --arg note "$note" --arg at "$(iso_utc "$(now_epoch)")" --arg dl "$decision_label" \
    --arg lo "$leftover" --arg lf "$label_failures" --arg sr "$stop_reason" --arg lof "$leftover_files" \
    --arg cg "$cut_gate" --arg cgr "$cut_gate_result" \
    --arg bk "$bound_key" --arg bv "$bound_value" \
    --arg rb "$round_bound" --arg rbk "$round_bound_key" --arg rbv "$round_bound_value" \
    --argjson wall "$(num_or_null "$wall")" --arg piExit "$pi_exit" --argjson rounds "$(num_or_null "$rounds")" \
    --arg rv "$review_verdict" --arg ri "$review_input" --arg rr "$review_restart" --arg rdx "$route_divergence" \
    --arg gate "$gate" --arg closed "$closed" --arg rc "$root_cause" --arg rt "$red_test" \
    --arg gw "$gate_waived" --arg gws "$gate_waived_suite" --arg ga "$gate_attribution" \
    --argjson usage "$usage" \
    --arg mb "$merged_branch" --arg mc "$merged_commits" --arg me "$merged_evidence" \
    --arg ms "$merged_sha" --arg adopted "$adopted" --argjson mr "$merge_refused" --argjson ld "$landing"
  printf 'recorded %s (#%s %s)\n' "$result" "$issue" "$verdict"
}

# What a landing's own commit caused is the one fact the state cannot derive and the report may not read from the
# tracker (issue #709): `gh run list --commit <sha>` answers the runs whose head is that commit, and the *push* run
# among them is the pipeline the landing triggered. Measured 2026-10-30 on this project's own landings
# (`openspec/changes/archive/2026-10-30-fix-landing-commit-is-scored/evidence/probe-gh-run-list.log`): a landing
# commit answers with its one `push` run, and one headSha carries a scheduled run beside it — so the newest run of a
# commit is not always the landing's, and the event filter is what makes the answer the landing's own.
#
# Three rules keep a stored number honest, the same three `report.sh` keeps:
#   * **one read per landing**, not per report and not per pass: an item that carries a score is not read again;
#   * **no run is not a green run**: no run yet, an unfinished run, or a tracker that cannot be read leaves the item
#     unscored and prints the reason, because a `false` written from an absent answer reads as a measurement;
#   * **the read cannot fail the item**: this runs on an item the run has already landed, so a network fault is
#     recorded, never raised, and the command's own status is 0 whether it read a run or not.
# The outcome of answering a recorded-open request again (issue #1507): the arm updates the landing's state and
# pass count in place instead of writing a second closure, so the item's original closure facts stay beside it.
cmd_landing_result() {
  require_state
  local issue="" state="" request="" check="" branch="" passes="" commit="" reason="" closed=""
  local merged_branch="" merged_commits="" merged_evidence="" merged_sha="" landing merged
  while [ $# -gt 0 ]; do
    case "$1" in
      --state) need_value "$@"; state="${2:-}"; shift 2 ;;
      --request) need_value "$@"; request="${2:-}"; shift 2 ;;
      --check) need_value "$@"; check="${2:-}"; shift 2 ;;
      --branch) need_value "$@"; branch="${2:-}"; shift 2 ;;
      --passes) need_value "$@"; passes="${2:-}"; shift 2 ;;
      --commit) need_value "$@"; commit="${2:-}"; shift 2 ;;
      --reason) need_value "$@"; reason="${2:-}"; shift 2 ;;
      --closed) need_value "$@"; closed="${2:-}"; shift 2 ;;
      --merged-branch) need_value "$@"; merged_branch="${2:-}"; shift 2 ;;
      --merged-commits) need_value "$@"; merged_commits="${2:-}"; shift 2 ;;
      --merged-evidence) need_value "$@"; merged_evidence="${2:-}"; shift 2 ;;
      --merged-sha) need_value "$@"; merged_sha="${2:-}"; shift 2 ;;
      --*) loop_die "landing-result: unknown argument $1" ;;
      *) [ -z "$issue" ] || loop_die "landing-result: issue given twice"; issue="$1"; shift ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "landing-result: usage: state.sh landing-result <issue> --state request-open|pr-merged|forge-merge-refused --request <n>" ;; esac
  case "$state" in request-open|pr-merged|forge-merge-refused) ;; *) loop_die "landing-result: --state must be request-open, pr-merged or forge-merge-refused" ;; esac
  case "$request" in ''|*[!0-9]*) loop_die "landing-result: --request needs the request's number" ;; esac
  case "$passes" in '') passes=0 ;; *[!0-9]*) loop_die "landing-result: --passes must be a number" ;; esac
  landing=$(jq -cn --arg s "$state" --argjson n "$request" --arg c "$check" --arg b "$branch" \
    --argjson p "$passes" --arg commit "$commit" --arg why "$reason" \
    '{state:$s, request:$n, check:(if $c == "" then null else $c end),
      branch:(if $b == "" then null else $b end), passes:$p,
      commit:(if $commit == "" then null else $commit end),
      reason:(if $why == "" then null else $why end)}') ||
    loop_die "landing-result: the landing could not be recorded"
  merged="null"
  if [ "$state" = pr-merged ] && { [ -n "$merged_branch" ] || [ -n "$merged_sha" ]; }; then
    merged=$(jq -cn --arg b "$merged_branch" --arg c "$merged_commits" --arg e "$merged_evidence" \
      --arg s "${merged_sha:-$commit}" \
      '{branch:$b, commits:$c, evidence:$e, sha:(if $s == "" then null else $s end)}') ||
      loop_die "landing-result: the merge could not be recorded"
  fi
  patch_state '
    .items |= map(if .issue == $i then
      .landed = $ld
      | (if $m != null then .merged = $m else . end)
      | (if $closed != "" then .closed = $closed else . end)
    else . end)' --argjson i "$issue" --argjson ld "$landing" --argjson m "$merged" --arg closed "$closed"
  printf 'landing #%s %s\n' "$issue" "$state"
}

cmd_adoption_refused() {
  require_state
  local issue="${1:-}" reason=""
  shift || true
  while [ $# -gt 0 ]; do
    case "$1" in
      --reason) need_value "$@"; reason="${2:-}"; shift 2 ;;
      --*) loop_die "adoption-refused: unknown argument $1" ;;
      *) loop_die "adoption-refused: usage: state.sh adoption-refused <issue> --reason TEXT" ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "adoption-refused: usage: state.sh adoption-refused <issue> --reason TEXT" ;; esac
  [ -n "$reason" ] || loop_die "adoption-refused: --reason is required — the refusal's own text is what the record quotes"
  jq -e --argjson i "$issue" '[(.excluded // [])[] | select(.issue == $i)] | length == 1' "$STATE_FILE" >/dev/null ||
    loop_refuse "adoption-refused: #$issue is not one exclusion of this run — the adoption's refusal is recorded on the pre-screen's own entry for it"
  jq -e --argjson i "$issue" '[(.items // [])[] | select(.issue == $i)] | length == 0' "$STATE_FILE" >/dev/null ||
    loop_refuse "adoption-refused: #$issue already has the item record this run wrote for it — a mechanism belongs to one record, and that one is the block's"
  patch_state '(.excluded = [.excluded[] | if .issue == $i then . + {mechanism:"unmergeable", adoptionRefusal:$r} else . end])' \
    --argjson i "$issue" --arg r "$reason"
  printf 'adoption refused: #%s recorded as unmergeable — the item stays work, and no decision is written for it\n' "$issue"
}

# The rework an item owes because its request no longer takes the base (issue #1586): the boundary pass records the
# branch and the paths the rebase refused over, and the pre-screen reads that record as work instead of waiting for a
# person to rebase by hand. It writes one exclusion per item, so a second boundary replaces the first record rather
# than stacking two briefs, and it never writes a decision label: the item is work, not a question.
cmd_rework_owed() {
  require_state
  local issue="" branch="" paths=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --branch) need_value "$@"; branch="${2:-}"; shift 2 ;;
      --paths) need_value "$@"; paths="${2:-}"; shift 2 ;;
      --*) loop_die "rework-owed: unknown argument $1" ;;
      *) if [ -z "$issue" ]; then issue="$1"; shift; else loop_die "rework-owed: usage: state.sh rework-owed <issue> --branch B --paths P"; fi ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "rework-owed: usage: state.sh rework-owed <issue> --branch B --paths P" ;; esac
  [ -n "$branch" ] || loop_die "rework-owed: --branch is required — the attempt is continued on the branch it names"
  # The attempts this branch already cost (#1584): a conflict a worker could not resolve comes back at every boundary
  # pass, and an unbounded retry spends a whole item cycle each time. The counter is per branch: the same branch
  # recorded again is one more attempt, a different branch is a fresh attempt at 1 (the item rebuilt its work).
  local prev_branch prev_attempts prev_started attempts
  prev_branch=$(jq -r --argjson i "$issue" '[(.excluded // [])[] | select(.issue == $i) | select((.mechanism // "") == "conflict-rework") | .branch // ""] | .[0] // ""' "$STATE_FILE" 2>/dev/null || true)
  prev_attempts=$(jq -r --argjson i "$issue" '[(.excluded // [])[] | select(.issue == $i) | select((.mechanism // "") == "conflict-rework") | (.attempts // 0)] | .[0] // 0' "$STATE_FILE" 2>/dev/null || true)
  # The count is a count of **worker turns**, not of boundary passes (#1588): a pass that looks at the same conflict
  # again is the same attempt observed twice, and incrementing on that alone exhausted the bound on four branches
  # nobody had worked — measured 2026-12-21, when #1495 read "reworked 2 times" with one worker turn never taken.
  # `rework-started` is what the start writes when it hands the branch to a worker; only that moves the count.
  prev_started=$(jq -r --argjson i "$issue" '[(.excluded // [])[] | select(.issue == $i) | select((.mechanism // "") == "conflict-rework") | (.started // false)] | .[0] // false' "$STATE_FILE" 2>/dev/null || true)
  case "$prev_attempts" in ''|*[!0-9]*) prev_attempts=0 ;; esac
  if [ "$prev_branch" = "$branch" ] && [ "$prev_started" = "true" ]; then attempts=$((prev_attempts + 1)); else attempts=1; fi
  patch_state '(.excluded = ((.excluded // []) | map(select(.issue != $i)) + [{issue: $i, mechanism: "conflict-rework", branch: $b, paths: $p, attempts: $a, started: false}]))' \
    --argjson i "$issue" --arg b "$branch" --arg p "$paths" --argjson a "$attempts"
  printf 'rework owed: #%s continues on %s — the base refused its landing over: %s (attempt %s)\n' \
    "$issue" "$branch" "${paths:-its own paths}" "$attempts"
}

# The marker the start writes when it hands a conflicting branch to a worker (#1588): the bound counts worker turns, so
# one turn is one attempt — a boundary pass that re-observes the same conflict is not a second one.
cmd_rework_started() {
  require_state
  local issue=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --*) loop_die "rework-started: unknown argument $1" ;;
      *) if [ -z "$issue" ]; then issue="$1"; shift; else loop_die "rework-started: usage: state.sh rework-started <issue>"; fi ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "rework-started: usage: state.sh rework-started <issue>" ;; esac
  patch_state '(.excluded = ((.excluded // []) | map(if .issue == $i and (.mechanism // "") == "conflict-rework" then .started = true else . end)))' \
    --argjson i "$issue"
}

# The table answers the run's questions on its own (#208, #211): which items were handled and how each ended —
# `outcome` plus the item's own recorded reason when that outcome is not a closure — what each one cost in
# clock time (the wall time `done --wall` records) and in spend (the tools it called, the tokens it used and
# what they cost, the largest context it reached, all read from the child's own event stream), and, after it,
# what the caller must do now. The columns are appended rather than interleaved so a reader that quoted the
# earlier shape keeps its columns in order.
#
# A figure nothing reported prints `-`, never `0`: a provider that streams no usage leaves zeros behind, and a
# zero in a column of numbers reads as a measurement that was made. The block's mechanism is the last column,
# because a column that arrives is appended: the spend beside it is totalled by mechanism from the table itself,
# `-` where no block stopped on one (issue #280).
