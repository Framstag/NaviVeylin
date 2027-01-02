#!/usr/bin/env bash
# prescreen.sh — the cheap, mechanical half of the eligibility gate, run before any agent process.
#
# The loop's gate has two halves and the split is the point (design D6): what a script can decide
# cheaply — its class is one this loop works, its status is not already in flight, its evidence needs a
# device rather than a judgement, a cited `File.kt:Symbol` names a declaration — is decided here, with no
# agent process; what only judgement can decide (one root cause, exactly one fix, a falsifiable
# WHEN/THEN, one capability) is carried into the queue as `pending` and decided by the worker in Phase B.
# A citation the tree does not hold is **reported** and refuses nothing (#281): the token is named in the
# item's record, and the item is queued.
#
# Claiming the whole gate as deterministic would be false, and a script that pretended otherwise would
# turn "this needs a decision" into "silently skipped" — the failure the run's report exists to prevent.
# The pre-screen is measured at 10-15 min per rejection saved: without it, 5 of 8 candidates were
# ineligible (`guidelines/Backlog.md` §7, "What an item costs").
#
# The candidate's text is read here (it is data, and the sensor reads it as data): the queue, the
# exclusions and the reported citations are the run's own output, so a rejected candidate is reported with
# the clause that rejected it rather than dropped silently.
#
# The refusals an item cannot escape by itself leave a trace in the tracker, not only in this run's
# state: the state is machine-local and the next `init` replaces it wholesale, so an authorised item the
# loop will never work was indistinguishable from one it has not reached yet (#163). The verdict label is
# a refusal — it states why the pre-screen declined and leaves the authorisation label untouched — and it
# is cleared on the first run whose verdict is no longer a refusal, so a repair is not silently frozen.
#
# Exit: 0 ok, 2 usage, 3 stop (nothing eligible), 5 refuse.
#
# Usage: prescreen.sh [--json] [--no-sensor] [--limit N] [--dry-run]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/leftovers.sh
source "$here/leftovers.sh"

json=0
sensor=1
write=1
limit=""
while [ $# -gt 0 ]; do
  case "$1" in
    --json) json=1; shift ;;
    --no-sensor) sensor=0; shift ;;
    --dry-run) write=0; shift ;;
    --limit) need_value "$@"; limit="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,31p' "$0"; exit 0 ;;
    *) loop_die "prescreen: unknown argument $1" ;;
  esac
done

limit_args=(); [ -z "$limit" ] || limit_args=(--limit "$limit")  # the caller's window, or the counted set (#1095)

loop_resolve
# The reading's own boundary (issue #1488): this pass's identifier and the moment it started reading travel with the
# queue write, so a start can name which reading offered its item after a later pass replaces the queue.
prescreen_id="prescreen-$(date +%s)-$$"
prescreen_read_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
loop_roles_load
profile=$(loop_profile)
separator=$(loop_compat_profile_value namespaceSeparator)
separator="${separator:-/}"

# One citation index for the whole pre-screen (`stale-citation-resolution` D1): the classifier's suffix test
# needs the file list, and a `git ls-files` per citation would fork per token.
ISSUES_CITATION_ROOT="$LOOP_ROOT"
export ISSUES_CITATION_ROOT
ISSUES_CITATION_INDEX=$(mktemp) || ISSUES_CITATION_INDEX=""
export ISSUES_CITATION_INDEX
if [ -n "$ISSUES_CITATION_INDEX" ]; then
  issues_citation_index_build "$LOOP_ROOT" "$ISSUES_CITATION_INDEX" || true
  trap 'rm -f "$ISSUES_CITATION_INDEX"' EXIT
fi

# One read of the backlog for the whole pre-screen (issue #1281): the candidates below are then answered from it
# instead of one `gh issue view` each — measured 2026-12-07, 65 open items and three and a half minutes before the first
# `round:` line. A snapshot that cannot be built leaves every read on the tracker, which is what every run did before.
if loop_issues_snapshot; then
  trap 'rm -rf "${LOOP_ISSUES_SNAPSHOT_DIR:-}" "${ISSUES_CITATION_INDEX:-}"' EXIT
fi

# The loop's rules are stated over the tracker's vocabulary, and every value is read from the profile's
# `roles` section — a second project renames its vocabulary in the profile, not in this script (D16).
vocabulary() { loop_compat_profile_value "$1"; }
queued_verdict=$(loop_role queuedVerdict)
held_verdict=$(loop_role heldVerdict)
# The verdict a candidate gets when something must land before it: the tracker's own `blockedBy` edge (#919), or
# this run's record of the item its change depends on blocked (#913). The value is the profile's, and the issue
# that holds it is appended as `:#N`, so the record names its predecessor. Empty is a project that does not block.
blocked_verdict=$(loop_role blockedVerdict)
decision_verdict=$(loop_role decisionAgent)
# The verdict for a candidate the tracker did not answer for. It is deliberately *not* a profile role: it names no
# judgement about the item, only that nothing is known about it, so it writes no label and reaches no other
# verdict's branch (issue #231's rule, applied to a single read).
unreadable_verdict="unreadable"
worked_classes="$(loop_role workedClasses)"
# The categories whose defects lead the queue, in the profile's order (this project: the tooling, the process and
# the proof rather than the shipped app). Empty is a project that wants no category priority, and the queue then
# keeps the class order alone — an absent key is a half-adapted profile, refused by `loop_roles_load`.
priority_categories="$(loop_role firstCategories)"
# Which classes that priority is for: this project leads on defects only, so a harness improvement is not another
# harness bug. A leading category's other classes are mixed in at the interval below rather than dropped.
priority_classes="$(loop_role firstCategoryClasses)"
# One leading-category item whose class is not in `firstCategoryClasses` after every N other items; 0 mixes none
# and leaves those items in the class order. A non-number is read as 0 rather than as a broken queue.
priority_every=$(loop_role firstCategoryEvery | head -1)
case "$priority_every" in ''|*[!0-9]*) priority_every=0 ;; esac
# The priority bands, in the profile's own order and spelling (D16): the band sorts first in the rank, and no band
# name lives in this engine. A project that declares no band section reads no band and keeps the ladder alone.
band_namespace=""
band_order=""
band_order_json='[]'
if jq -e '.bands // empty' "$profile" >/dev/null 2>&1; then
  band_edges=$(issues_core Bands edges --profile "$profile" 2>/dev/null) || band_edges=""
  band_order=$(printf '%s\n' "$band_edges" | awk 'NF { print $1 }')
  band_meta=$(issues_core Bands meta --profile "$profile" 2>/dev/null) || band_meta=""
  band_namespace=$(printf '%s\n' "$band_meta" | sed -n 's/^namespace=//p')
  band_order_json=$(printf '%s\n' "$band_order" | jq -R -s 'split("\n") | map(select(length > 0))')
fi
# The label a person writes on an item to say "work this next" — the queue's only per-item override, read from the
# profile so that no engine spells the value (D16). Empty is a project whose backlog nobody pins, and the queue then
# ranks by the category key, the class order and the issue number alone.
next_up_agent=$(loop_role nextUpAgent)
next_up_label=""
[ -z "$next_up_agent" ] || next_up_label="agent${separator}${next_up_agent}"
refused_classes="$(loop_role refusedClasses)"
inflight_status=$(loop_role inFlightStatus)
device_status=$(loop_role deviceStatus)
device_agent=$(loop_role deviceAgent)
# The command that answers whether this host has a device a child may drive (#1660). Empty is a project whose device
# work stays on the host, which is what every project got before the key existed: the engine may not name a serial, a
# platform tool or a device, so the profile declares the probe and the engine reads its exit status alone.
device_probe=$(jq -r '.checks.deviceAttached // ""' "$profile" 2>/dev/null | head -1)
# The surface each category's items need, from the profile (#1748): a category absent here needs no particular surface,
# which is every profile's behaviour before the key existed, and a profile that declares none serves every item.
device_surfaces=$(jq -c '.deviceSurfaces.byCategory // {}' "$profile" 2>/dev/null | head -1)
[ -n "$device_surfaces" ] || device_surfaces='{}'
hold_status=$(loop_role holdStatus)
# The label an escalation writes, and the state it leaves beside it: an item carrying either has already been
# decided about, by this loop, and is its owner's until a person answers it (#183).
decision_label="agent${separator}${decision_verdict}"
# The loop's own per-item live claim (issue #1773): `agent/in-progress`, written at `pick` and removed at `unpick`
# on every exit path. It is NOT the `status/in-flight` marker, which a person writes under the change convention
# (`update-issue/SKILL.md`) and the loop never touches: an item is held only on this mark, or on the run's own
# record, never on the bare marker.
in_progress_agent=$(loop_role inProgressAgent)
in_progress_label=""
[ -z "$in_progress_agent" ] || in_progress_label="agent${separator}${in_progress_agent}"
# The label a shaping verdict writes beside its hold — the loop's own ask that the item be split. A hold a person
# parked by hand leaves the same status and no such label, and the report reads this one to tell them apart (#1067),
# from this record and never from the tracker. Empty is a project with no shaping inbox: then no request exists.
shaping_agent=$(loop_role shapingAgent)
shaping_label=""
[ -z "$shaping_agent" ] || shaping_label="agent${separator}${shaping_agent}"
settled_statuses="$(loop_role settledStatuses)"
# The tracker's own classification, and the one value of it this project treats as a container (`guidelines/Backlog.md`
# §3, capability `issue-backlog`). Empty is a tracker in which no type is a container: the guard below then never
# fires, which is why the key is optional and why a project whose account has no such type behaves as before.
container_type=$(loop_role containerType)
container_verdict="container"
# The family a live change lives in (#1883): the arm below asks whether the change a task names is in it, and an
# archived change is not, so the arm stops firing the moment the change lands and the item is offered again.
named_task_dir=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
named_task_dir="${named_task_dir:-openspec/changes}"
# The epics this run already has in flight (the owner's question, 2027-01-01): the record carries the tracker's parent
# link beside the class and the change (`state-item.sh`), so the set is a read of the run's own state and no second
# tracker call. `LOOP_EPIC_WIP=0` is the engine as it was — every task ranked on its own band alone.
epic_wip=$(loop_conf_value LOOP_EPIC_WIP)
case "$epic_wip" in ''|*[!0-9]*) epic_wip=3 ;; esac
epic_in_flight=""
if [ "$epic_wip" -gt 0 ] && [ -n "${LOOP_STATE_FILE:-}" ] && [ -r "$LOOP_STATE_FILE" ]; then
  epic_in_flight=$(jq -r '[.items[]? | select((.parent // "") != "" and ((.result // "") != "closed")) | (.parent | tostring)] | unique | join(" ")' "$LOOP_STATE_FILE" 2>/dev/null || printf '')
fi
epic_in_flight_count=0
[ -z "$epic_in_flight" ] || epic_in_flight_count=$(printf '%s\n' "$epic_in_flight" | tr ' ' '\n' | grep -c . || true)
# The reads window an eligible item must fit inside, and the shaping verdict an item past it takes (issue #1311).
# `0` disables the rule, which is what a project with no measurement behind it wants.
reads_max=$(loop_conf_value LOOP_ITEM_READS_MAX)
case "$reads_max" in ''|*[!0-9]*) reads_max=0 ;; esac
# The attempts a conflicting request's branch is given before the run stops reworking it (#1584). A bound of `0` would
# disable the drain's only terminating condition, so an unreadable value falls back to 2 — one attempt to resolve, one
# to repair what the first attempt got wrong, then the owner's.
rework_bound=$(loop_conf_value LOOP_REWORK_ATTEMPTS)
case "$rework_bound" in ''|*[!0-9]*) rework_bound=2 ;; esac
[ "$rework_bound" -ge 1 ] || rework_bound=2
# The verdict a deferred item takes (#1584): a reservation defers, it does not park, so the word is the engine's own and
# writes no label — the item's state belongs to its owner and to the branch that holds the path.
deferred_verdict="defer"
# The verdict is the profile's own shaping word for a too-wide item, read as a literal the profile actually names —
# a role the profile does not carry falls back to the word `labels.sh` files under, and never invents a new one.
too_wide_verdict=""
while IFS= read -r named; do
  [ "$named" = "too-wide" ] && too_wide_verdict="$named" && break
done < <(loop_role shapingVerdicts)
[ -n "$too_wide_verdict" ] || too_wide_verdict="too-wide"
is_refused_class() { [ -n "$refused_classes" ] && printf '%s\n' "$refused_classes" | grep -qxF "$1"; }
is_settled_status() { [ -n "$settled_statuses" ] && printf '%s\n' "$settled_statuses" | grep -qxF "$1"; }
# Does this host have a device a child may drive? The answer is the project's (#1660): the probe is a command of the
# profile, told `LOOP_SLOT` so that a project whose device belongs to one slot answers `no` for the other, and its exit
# status is the whole of what this engine reads. Its first line is kept for the record, so an item a probe allowed to
# be worked carries the device's identity in its evidence beside the verdict it keeps.
#
# The line may also carry the surface the device offers, as `surface=<token>`, and an item whose category the profile
# ties to a surface needs that token (#1748): the engine keeps no surface of its own — the token is compared against
# the value the profile names — so a probe written before the key reports none and serves every category, exactly as
# before.
device_probe_reason=""
device_probe_surface=""
device_probe_answers() {
  [ -n "$device_probe" ] || return 1
  local path out status
  case "$device_probe" in
    /*) path="$device_probe" ;;
    *) path="$LOOP_ROOT/$device_probe" ;;
  esac
  [ -f "$path" ] || return 1
  out=$(bash "$path" 2>/dev/null)
  status=$?
  device_probe_reason=$(printf '%s\n' "$out" | sed -n '1p')
  device_probe_surface=$(printf '%s\n' "$device_probe_reason" | sed -n 's/.*[[:space:]]surface=\([^[:space:]]*\).*/\1/p')
  [ "$status" -eq 0 ]
}
# Does the answer serve every category the item carries? A category the profile ties to no surface needs none, and a
# profile that ties none serves every item — the compatibility promise of #1748.
device_surface_serves() { # <labels-json>
  local cats
  cats=$(label_values "$1" category)
  [ -n "$cats" ] || return 0
  printf '%s\n' "$device_surfaces" | jq -e --arg cats "$cats" --arg surface "${device_probe_surface:-}" '
    ($cats | split(",")) as $c
    | [to_entries[] | select(.key as $k | $c | index($k)) | .value] as $want
    | ($want | length) == 0 or (($want - [$surface]) | length) == 0
  ' >/dev/null 2>&1
}
allowed_authors=$(vocabulary allowedAuthors)
# The refusal labels: the verdicts an item cannot escape by itself, and therefore the ones that must be
# readable from the tracker rather than from the run. A project renames them here, not in this script (D16).
# `excludedStaleAgent` is read although this script no longer writes it: an item still carrying
# `agent/excluded-stale` from a run before #281 sheds it on the first run whose verdict is not a refusal.
refusal_stale=$(loop_role excludedStaleAgent)
refusal_feature=$(loop_role excludedFeatureAgent)
refusal_settled=$(loop_role excludedSettledAgent)
for refusal in "$refusal_stale" "$refusal_feature" "$refusal_settled"; do
  [ -z "$refusal" ] || refusal_labels="${refusal_labels:-}agent${separator}${refusal} "
done
refusal_labels="${refusal_labels:-}"

label_value() { # label_value <labels-json> <namespace> -> the value, or empty
  printf '%s' "$1" | jq -r --arg n "$2" --arg s "$separator" \
    '[.[] | select(.name | startswith($n + $s)) | (.name | ltrimstr($n + $s))] | .[0] // ""'
}
# Every value an item carries for one namespace, comma-joined: an item may carry two agent values at once — the
# authorisation one and the device one — and a question about the second cannot be answered by `label_value`, which
# stops at the first.
label_values() { # label_values <labels-json> <namespace> -> the values, comma-joined
  printf '%s' "$1" | jq -r --arg n "$2" --arg s "$separator" \
    '[.[] | select(.name | startswith($n + $s)) | (.name | ltrimstr($n + $s))] | join(",")'
}

# One prerequisite of a candidate, in two reads that answer the same question ("what must land first?"). The
# tracker's `blockedBy` edge is the declaration, and it is open exactly when the issue blocking it is not CLOSED —
# the edge is left in place after the predecessor lands, so the state is what clears it and no write of ours does.
#
# The run's own record is the case the tracker cannot state (#913): a run measured at 2026-11-14T13:41:53Z
# recorded #898 `blocked` and then started the six items that name the same change — 160 turns and 25 m 31 s for
# 0 landings. Those items carried no edge to each other; what they shared was the change, whose earlier task was
# the prerequisite that never landed. So a candidate whose change this run recorded `blocked` waits on that item,
# and the verdict names it. A bound-ended record is not a prerequisite failure (`state.sh next`'s own rule), and an
# item is never blocked by itself.
blocked_by_of() { # <issue-json> <number> <body> <blocked-items-json> → `<source>\t<number>` or empty
  local issue_json="$1" number="$2" body="$3" within_run="$4" blocker source="tracker" change
  blocker=$(printf '%s' "$issue_json" | jq -r '
    [.blockedBy.nodes[]? | select((.state // "OPEN") != "CLOSED") | .number] | .[0] // ""' 2>/dev/null)
  if [ -z "$blocker" ]; then
    change=$(issues_change_of "$body")
    [ -n "$change" ] || return 0
    blocker=$(printf '%s' "$within_run" | jq -r --arg c "$change" --argjson n "$number" '
      [.[] | select(.change == $c and .issue != $n) | .issue] | .[0] // ""' 2>/dev/null)
    source="run"
  fi
  [ -n "$blocker" ] || return 0
  printf '%s\t%s\n' "$source" "$blocker"
}

# The citation sensor: which citation does the item carry that the tree does not hold? It **reports** — the
# verdict it used to produce is gone (#281) — and the token is what the record names for a reader.
# The rule is `tools/issues/lib.sh`'s (`stale-citation-resolution` D1): **one** definition of what a citation is
# — asked here and by `tools/issues/resolve-stale.sh`, so the two cannot disagree about a body — rather than
# "this token is not at the repository root". That crude extraction was wrong about 48 of 49 verdicts on
# 2026-10-18 (#164).
stale_citations_of() {
  issues_stale_citations_of "$1
$2"
}

cited_symbols_of() {
  printf '%s\n%s\n' "$1" "$2" |
    grep -oE '[A-Za-z0-9_][A-Za-z0-9_./-]*\.[A-Za-z0-9]+:[A-Za-z_][A-Za-z0-9_]*' |
    sort -u || true
}

# A fix that has to be committed inside the submodule is not work this loop can deliver: neither the run nor
# `worktree.sh end-item` may commit or push there, so the item is a person's patch followed by the gitlink bump —
# and a run that admits it spends a worker phase, a review and a decision slot to reach exactly that (issue #254,
# measured on #30, #60 and #122 of the 2026-10-22 run; the owner's answer on #60 was a pre-screen rule as the
# durable guard). The signal is the author's **stated claim** — a line of its own beginning
# `The fix lands in the submodule` — and never the submodule's path or its name: a body quotes the path as the file
# a dirty tree was seen on, and reading that as the claim parked three items of the loop's own tooling with
# `needs-decision` before any run could take them (#309, #310, #305; issue #314). The match is a line prefix, so a
# body that quotes the marker inline, in backticks or as an example is quoting it and stays eligible.
submodule_path=$(loop_conf_value LOOP_SUBMODULE_PATH)
states_the_fix_lands_in_the_submodule() { # <title> <body> → 0 when the author states the claim on a line of its own
  local marker='The fix lands in the submodule'
  [ -n "$submodule_path" ] || return 1
  printf '%s\n%s\n' "$1" "$2" | grep -q "^$marker"
}

# The base every item of this run descends from: the branch question below is asked against it, exactly as
# `worktree.sh start-item`'s own check asks it.
run_base=$(loop_state get run.base 2>/dev/null || true)

# The whole `fix/issue-*` ref namespace, read once for the pass (issue #1578): every branch question below —
# the previous attempt and the begun-work rank — answers from this list, so a queue of N candidates spawns one
# `git for-each-ref` and not one per candidate. `for-each-ref` lists the refs sorted by refname, exactly as the
# per-item read did, so filtering this list by the item's own prefix answers what the per-item read answered.
fix_refs=""
if [ -n "$run_base" ]; then
  fix_refs=$(git -C "$LOOP_ROOT" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-*' 2>/dev/null || true)
fi

# The repository sensor: does the item already have an attempt behind it? Whether an item was attempted is
# held by git and not by the tracker — a run that died before it could label anything leaves its branch and
# nothing else (#175) — so the pre-screen asks the same question the start asks: a commit on the item's
# branch whose *patch* the run's base does not carry *is* the previous attempt's work. Patch identity, never
# ancestry (issue #228): a branch the base landed as a commit of the loop's own is a leftover, and a leftover is
# not a decision. It is asked on the branch name's *prefix*, because the slug is not known before the title is
# read, and only the start creates the branch, so the start's own check stays the authoritative one.
previous_attempt_branch_of() { # <issue> → the branch that carries work the run's base does not, or nothing
  [ -n "$run_base" ] || return 0
  local branch carried
  while IFS= read -r branch; do
    [ -n "$branch" ] || continue
    case "$branch" in fix/issue-"$1"-*) ;; *) continue ;; esac
    # a branch git cannot compare is read as carrying work: the refusal is the safe side of that answer
    if ! carried=$(loop_unlanded_commits "$LOOP_ROOT" "$run_base" "$branch"); then
      printf '%s\n' "$branch"
      return 0
    fi
    if [ -n "$carried" ]; then
      printf '%s\n' "$branch"
      return 0
    fi
  done <<< "$fix_refs"
}

# The work an item has already begun (issue #1541): a kept branch that carries commits the base does not is work a
# start from nothing pays for a second time — measured 2026-12-20, 22 open items held a finished change whose branch no
# longer took the base while the run worked items nobody had started. The question is the branch rule's own, asked of
# `worktree.sh branch-state` exactly as the record below asks it, so the queue cannot disagree with the verdict about
# what a branch carries; `landed` and `absent` are the two answers that mean the branch holds nothing of the item's.
begun_branch_of() { # <issue> → the branch whose work the base does not carry, or nothing
  [ -n "$run_base" ] || return 0
  local branch state
  while IFS= read -r branch; do
    [ -n "$branch" ] || continue
    case "$branch" in fix/issue-"$1"-*) ;; *) continue ;; esac
    state=$(bash "$LOOP_DIR/worktree.sh" branch-state "$1" "$branch" 2>/dev/null | cut -f1)
    case "$state" in
      ''|landed|absent) continue ;;
    esac
    printf '%s\n' "$branch"
    return 0
  done <<< "$fix_refs"
}

# The question a person has already answered about this branch (#847). The answer `tools/issues/answer.sh` records
# carries the question it answers on a marker line, and the branch rule's question names the attempt it is about —
# the branch and the head commit it carries — so an answer whose marker names *this* attempt is the owner speaking
# about it. An answer recorded before a question named its attempt carries the branch alone, and it is read as an
# answer about that branch: there was no attempt identity to bind it to.
#
# The fallback is the answer path's own (issue #196): an answer written before the marker existed has no question
# of its own, so the nearest earlier comment that is not itself an answer is the one it answered.
branch_question_answered() { # <issue> <branch> <head> → the question the answer quotes, or nothing
  local issue="$1" branch="$2" head="$3" comments first answers asked="" q answer="" answered_head=""
  [ -n "$head" ] || return 0
  comments=$(loop_issue_json "$issue" --comments 2>/dev/null) || return 0
  [ -n "$comments" ] || return 0
  # One line per comment: its first non-empty line — where both the answer path and the queue read a question —
  # and the question its own marker names, when it carries one.
  while IFS=$'\t' read -r first answers; do
    case "$first" in
      Decision:*)
        q="$answers"
        [ -n "$q" ] || q="$asked"
        case "$q" in
          *"$branch"*"head $head"*) answer="$q" ;;
          *"$branch"*"head "*)
            # An answer bound to another head of this same branch is still this branch's answer when that head is an
            # ancestor of the current one: every item boundary rebases a standing branch, which rewrites its head, and an
            # answer that expires on the pass's own rewrite is the same question asked for ever (issue #1575). Measured
            # 2026-12-20: the same fifteen branches were answered at 10:00, at 19:57 and again at 20:27.
            answered_head=$(printf '%s' "$q" | sed -n 's/.*head \([0-9a-f]\{7,\}\).*/\1/p' | head -1)
            if [ -n "$answered_head" ] &&
               git -C "$LOOP_ROOT" merge-base --is-ancestor "$answered_head" "$head" 2>/dev/null; then
              answer="$q"
            fi
            ;;
          *"$branch"*) answer="$q" ;;     # recorded before a question named its attempt
        esac
        ;;
      *) [ -n "$first" ] && asked="$first" ;;
    esac
  done < <(printf '%s' "$comments" | jq -r '
    (.comments // [])[]
    | ( ( .body // "" ) | split("\n") | map(gsub("^[ \t]+|[ \t]+$"; "")) | map(select(. != "")) ) as $lines
    | [ ($lines[0] // "")
        , ([ $lines[] | select(startswith("<!-- answers: ") and endswith(" -->"))
             | ltrimstr("<!-- answers: ") | rtrimstr(" -->") ] | .[0] // "") ]
    | @tsv' 2>/dev/null)
  [ -z "$answer" ] || printf '%s\n' "$answer"
}

# ── selection ────────────────────────────────────────────────────────────────────────────────────

# The boundary pass runs before the branch question is asked (issue #1459/#1483/#1497): a standing request the
# base moved under is offered to the rebase here, so the re-read of branch-state answers a state the run may work
# and the owner's question is asked only when that second read still says the branch's commit is the run's to leave
# alone. A dry run writes nothing and skips the pass.
if [ "$write" -eq 1 ]; then
  rebase_conflicting_requests >&2
fi

candidates_json=$(loop_issue_tool list.sh --eligible-only --json ${limit_args[@]+"${limit_args[@]}"} 2>/dev/null) ||
  loop_die "prescreen: the issue tooling could not list eligible items"
[ -n "$candidates_json" ] || candidates_json='[]'

# The categories this slot may take (the owner's rule of 2026-12-23, a second run beside the first): two runs of this engine
# share one tracker, so each screens the *population it was started for* and the two never offer the same item. An empty
# value — the default, and every project that runs one slot — filters nothing, so slot 1 screens exactly as it always did.
# The categories are the project's own label values (`category/<value>`), read from the profile's vocabulary rather than
# spelled here.
slot_categories="${LOOP_SLOT_CATEGORIES:-$(loop_conf_value LOOP_SLOT_CATEGORIES)}"
case "$slot_categories" in
  ''|*[!A-Za-z0-9,._/-]*) ;;
  *)
    candidates_json=$(printf '%s' "$candidates_json" | jq -c --arg cats "$slot_categories" '
      ($cats | split(",") | map(gsub("^[[:space:]]+|[[:space:]]+$"; "")) | map(select(length > 0)) | map("category/" + .)) as $want
      | [ .[] | select([.labels[]? | if type == "object" then .name else . end] | any(. as $l | $want | index($l))) ]' 2>/dev/null) ||
      candidates_json='[]'
    [ -n "$candidates_json" ] || candidates_json='[]'
    ;;
esac

# What this run has already recorded `blocked` (#913), read once rather than per candidate: a run's item carries the
# change it was worked as, so the items that share a blocked item's change are the ones its unlanded prerequisite
# holds. A record the run's own bound ended is not a prerequisite failure — `state.sh next` reads the same field the
# same way — and an item with no change depends on nothing this read can name.
blocked_within_run='[]'
if [ -n "$LOOP_STATE_FILE" ] && [ -r "$LOOP_STATE_FILE" ]; then
  blocked_within_run=$(jq -c '
    [.items[]? | select(.result == "blocked" and (.stopReason // "") != "bound" and (.change // "") != "")
     | {change: .change, issue: .issue}]' "$LOOP_STATE_FILE" 2>/dev/null) || blocked_within_run='[]'
fi
[ -n "$blocked_within_run" ] || blocked_within_run='[]'

# The item this run recorded with its change request waiting (issue #1485), read once from the run's own record:
# the item is offered to the boundary as the request it carries, not queued again for a child.
request_open_within_run='[]'
if [ -n "$LOOP_STATE_FILE" ] && [ -r "$LOOP_STATE_FILE" ]; then
  request_open_within_run=$(jq -c '
    [.items[]? | select((.landed.state // "") == "request-open")
     | {issue: .issue, request: (.landed.request // null)}]' "$LOOP_STATE_FILE" 2>/dev/null) || request_open_within_run='[]'
fi
[ -n "$request_open_within_run" ] || request_open_within_run='[]'

# The rework this run's boundary pass recorded (issue #1586), read once from the same record: a request whose branch no
# longer takes the base is not the owner's to rebase, it is the item's own work. The record carries the branch the
# attempt is continued on, and the paths the rebase refused over are what the worker's brief quotes.
rework_within_run='[]'
if [ -n "$LOOP_STATE_FILE" ] && [ -r "$LOOP_STATE_FILE" ]; then
  rework_within_run=$(jq -c '
    [(.excluded // [])[] | select((.mechanism // "") == "conflict-rework")
     | {issue: .issue, branch: (.branch // ""), paths: (.paths // ""), attempts: (.attempts // 1)}]' "$LOOP_STATE_FILE" 2>/dev/null) || rework_within_run='[]'
fi
[ -n "$rework_within_run" ] || rework_within_run='[]'
# A rework is a candidate the tracker may not offer (#1584): its own labels can still say `in-progress` because an
# earlier run held it, and a closed item has no labels to say anything at all. The record this run wrote about its own
# work is the authority for that work, so its items are screened where the tracker answers nothing — otherwise the
# drain is armed and can never fire, which is what the 2026-12-21 pass did with all five of its records.
rework_numbers=$(printf '%s' "$rework_within_run" | jq -c '[.[].issue]' 2>/dev/null || true)
[ -n "$rework_numbers" ] || rework_numbers='[]'
candidates_json=$(printf '%s' "$candidates_json" | jq -c --argjson extra "$rework_numbers" '
  . as $c | ($c | map(.number)) as $have | $c + (($extra - $have) | map({number: .}))' 2>/dev/null) || true
[ -n "$candidates_json" ] || candidates_json='[]'

# The paths a live change request already changes (#1584): an item whose own text names one of them is not offered while
# that branch is live, because two items over one file cannot both land — the second is a rework before it is a request.
# Read once per pass and never per item: one `git diff --name-only` for the whole live set, and the candidate's own
# reading is a grep over the body this screen already holds. An empty set — a project with no open request, a forge that
# could not answer — leaves every item screened exactly as before, because a reservation nothing can prove is no guard.
hot_paths=""
# The same set, kept per branch: a rework continues the attempt on its own branch (#1586), so the paths that branch
# changes are the item's own work and not a reservation against it. Measured 2026-12-22: eight rework records were
# written by the boundary pass in one launch and every one of them was deferred — `#1493 defer: the item names a path a
# live change request already changes` — because its own branch is the live request that holds the path.
hot_by_branch=$(mktemp) || loop_die "prescreen: could not create the hot-path map"
trap 'rm -f "$hot_by_branch"' EXIT
if [ "$write" -eq 1 ]; then
  live_branches=$(gh pr list --limit 100 --json headRefName 2>/dev/null | jq -r '.[].headRefName // empty' 2>/dev/null || true)
  # The base a live branch is read against: the remote's copy when the project has one, the local base otherwise — a
  # fresh checkout that has pushed nothing has no `origin/main` and every live set would read as empty (#1584).
  base_ref="origin/main"
  git -C "$LOOP_ROOT" rev-parse --verify --quiet "${base_ref}" >/dev/null 2>&1 || base_ref="main"
  for live_branch in $live_branches; do
    [ -n "$live_branch" ] || continue
    changed=$(git -C "$LOOP_ROOT" diff --name-only "${base_ref}...${live_branch}" 2>/dev/null || true)
    [ -n "$changed" ] && hot_paths="${hot_paths}${changed}
"
    [ -z "$changed" ] || printf '%s\n' "$changed" | awk -v b="$live_branch" 'NF { print b "\t" $0 }' >> "$hot_by_branch"
  done
  hot_paths=$(printf '%s' "$hot_paths" | sort -u)
fi


# The child a bound ended (#938), read once for the same reason and from the same record: an epic that spent this
# run's slot and collected nothing from it takes no further one, and the children it still holds are the candidates
# that would have spent it. `bound` is the one mechanism a cut carries (`state.sh done --result cut --stop-reason
# bound`), and an older tree that wrote the same fact as `blocked` with `bound` is read here too (issue #790). A
# record with no parent is no child of a container and names none.
cut_within_run='[]'
if [ -n "$LOOP_STATE_FILE" ] && [ -r "$LOOP_STATE_FILE" ]; then
  cut_within_run=$(jq -c '
    [.items[]? | select(.parent != null)
     | select(.result == "cut" or (.result == "blocked" and (.stopReason // "") == "bound"))
     | {issue: .issue, parent: .parent, boundKey: (.boundKey // ""), boundValue: (.boundValue // "")}]' \
    "$LOOP_STATE_FILE" 2>/dev/null) || cut_within_run='[]'
fi
[ -n "$cut_within_run" ] || cut_within_run='[]'

# The items this run's own record claims in flight (issue #1773): `.live[]` names the item a `start` recorded, and
# `.projection[<issue>].inFlight` mirrors the `pick`. A `status/in-flight` marker a person wrote is a hold only
# while this record — or the loop's own `agent/in-progress` mark — names the item; the marker alone holds nothing.
inflight_within_run='[]'
if [ -n "$LOOP_STATE_FILE" ] && [ -r "$LOOP_STATE_FILE" ]; then
  inflight_within_run=$(jq -c '
    [ ((.live // [])[] | .issue),
      ((.projection // {}) | to_entries[] | select((.value.inFlight // "no") == "yes") | (.key | tonumber)) ]
    | unique' "$LOOP_STATE_FILE" 2>/dev/null) || inflight_within_run='[]'
fi
[ -n "$inflight_within_run" ] || inflight_within_run='[]'

# Two open changes describing one item (#931): the pre-screen is where a picked item learns it, because the archive
# that exposes the collision is the one place a session has already spent its planning half. The reading is the
# project's artifact check — its own fifth class — so the class keeps one owner and this screen greps that finding
# for the item's number instead of re-deriving the walk over the open set. The check is a path the project records
# (`LOOP_ARTIFACT_CHECK`), never a literal here, and an empty value is a project with no open set to hold to it:
# its items are screened exactly as before.
issue_collisions=""
artifact_check=$(loop_conf_value LOOP_ARTIFACT_CHECK)
artifact_check="${artifact_check:-}"
if [ -n "$artifact_check" ] && [ -f "$LOOP_ROOT/$artifact_check" ]; then
  issue_collisions=$(bash "$LOOP_ROOT/$artifact_check" --root "$LOOP_ROOT" 2>&1 |
    grep -E '^::error::.*name one issue \(#[0-9]+\)' || true)
fi

# The tracker writes the refusals need are collected here and applied once, after the queue is written, so
# a pre-screen that dies mid-selection changes no item (the labels are the run script's, never a child's).
label_writes=$(mktemp) || loop_die "prescreen: could not create the label write list"
# The verdict line a refused tier-B item carries onto the tracker is queued here, beside the label writes, and
# applied after the queue for the same reason: a pre-screen that dies mid-selection changes no item. A comment and
# not a label, because the label a change-not-ready item carries is the shaping inbox's to define — this refusal
# states the checker's own verdict and leaves the item open.
comment_writes=$(mktemp) || loop_die "prescreen: could not create the comment write list"

records='[]'
count=$(printf '%s' "$candidates_json" | jq 'length')
unreadable_count=0
read_err=$(mktemp) || loop_die "prescreen: could not create the read error file"
# The trap cleans both temporary files: the label write list and the one candidate's stderr it holds at a time.
trap 'rm -f "$label_writes" "$read_err" "$comment_writes"' EXIT
# The counter is this screen's own. Every other engine file spells its own index `i`, which a static reader of the
# engine then sees as one name one file assigns and the others read — state no process ever shares, and the table
# refuses a row for it (`driver#theSharedNamesAreDeclared`). A spelling only this file uses keeps the screen's counter
# out of that reading.
scan_index=0
while [ "$scan_index" -lt "$count" ]; do
  number=$(printf '%s' "$candidates_json" | jq -r ".[$scan_index].number")
  scan_index=$((scan_index + 1))
  # One candidate the tracker did not answer for is *unknown*, never "no" — and never the end of the screen. Until
  # 2026-10-27 a single failed `gh issue view` ended the pre-screen (and the run) on the first flaky answer, so a
  # 321-candidate screen was worth one socket; what killed it was not even recorded, because the seam's retry and
  # its `tracker-unreachable` verdict went to /dev/null (#231). The item is recorded with the CLI's own words, the
  # queue is still built from the candidates that did answer, and the count below decides whether the run has an
  # answer at all.
  if ! issue=$(loop_issue_json "$number" 2>"$read_err"); then
    unreadable_count=$((unreadable_count + 1))
    read_error=$(tr '\n' ' ' < "$read_err" | sed -e 's/  */ /g' -e 's/ $//')
    printf 'pre-screen: the tracker could not be read for #%s — %s (recorded as %s, the screen continues)\n' \
      "$number" "${read_error:-the CLI gave no message}" "$unreadable_verdict" >&2
    record=$(jq -n --argjson issue "$number" --arg verdict "$unreadable_verdict" \
      --arg reason "the tracker could not be read for this item, so nothing is decided about it — ${read_error:-the CLI gave no message}" '
      {issue:$issue, title:"", class:"", category:"", status:"", author:"", band:null, verdict:$verdict, reason:$reason,
       evidence:"", absentCitation:"", rank:null, alreadyEscalated:false, pinned:false, parent:null,
       gates:{oneRootCause:"pending", oneFix:"pending", falsifiable:"pending", oneCapability:"pending"}}')
    records=$(printf '%s' "$records" | jq -c --argjson r "$record" '. + [$r]')
    continue
  fi
  labels=$(printf '%s' "$issue" | jq -c '[.labels[]? | if type == "string" then {name: .} else . end]')
  title=$(printf '%s' "$issue" | jq -r '.title // ""')
  body=$(printf '%s' "$issue" | jq -r '.body // ""')
  author=$(printf '%s' "$issue" | jq -r '.author.login // ""')
  class=$(label_value "$labels" class)
  category=$(label_value "$labels" category)
  status=$(label_value "$labels" status)
  band=""
  if [ -n "$band_namespace" ]; then
    band=$(label_value "$labels" "$band_namespace")
    if [ -n "$band" ] && ! printf '%s\n' "$band_order" | grep -qxF "$band"; then
      printf 'pre-screen: #%s carries %s%s%s, which the profile does not declare — treated as no band\n' \
        "$number" "$band_namespace" "$separator" "$band" >&2
      band=""
    fi
  fi
  # The pin is a rank, never a gate: it is read here beside the class and the category and decides nothing about the
  # item's verdict, so a pinned item that is on hold, unauthorised or in flight is excluded exactly as it would be
  # without the label.
  pinned=0
  if [ -n "$next_up_label" ] &&
     printf '%s' "$labels" | jq -e --arg l "$next_up_label" 'any(.[]; .name == $l)' >/dev/null; then
    pinned=1
  fi
  gh_state=$(printf '%s' "$issue" | jq -r '.state // "OPEN"')
  # The issue's type is the tracker's classification and it is orthogonal to the authorisation, the state and the
  # tier: a container is a real item that is never *work*. `// ""` keeps a tracker without types, and a fixture
  # written before this field, reading exactly as before.
  issue_type=$(printf '%s' "$issue" | jq -r '.issueType.name // ""')
  # The item's own words, read once here because two arms below decide from them: the container statement
  # (issue #1883) and nothing else yet. `body` is a field `loop_issue_json` already asks for (`lib.sh`), so this
  # costs a read of the JSON the screen already holds and no second tracker call.
  issue_body=$(printf '%s' "$issue" | jq -r '.body // ""')
  # The change the item is a *task of*, when its prose says so (issue #1883): 22 open items name a live change and
  # one of that change's task rows, and none of them is work of its own — the change carries the row, so working the
  # item produces a second plan beside the first. The task number is the discriminator: a tier-B finding names a
  # change as its *plan* and states no task, and that is exactly the work this must not defer.
  named_task_change=$(issues_named_change "$issue_body")
  named_task_number=$(issues_named_task "$issue_body")
  # …and the item that **owns** that change, from the change's own declaration (issue #1883): `.openspec.yaml` carries
  # `x-issue: <n>`, so the tree says which item the plan belongs to and the screen does not have to infer it from prose.
  # An item that names a live change which belongs to a different item is a task of that change, and the change is
  # worked as a whole — this read is the discriminator, and a change with no `x-issue` is not read as one.
  named_task_owner=""
  if [ -n "$named_task_change" ] && [ -f "$named_task_dir/$named_task_change/.openspec.yaml" ]; then
    named_task_owner=$(grep -oE '^[[:space:]]*x-issue:[[:space:]]*[0-9]+' "$named_task_dir/$named_task_change/.openspec.yaml" 2>/dev/null |
      grep -oE '[0-9]+$' | head -1)
  fi
  # The epic this item belongs to (issue #920): the tracker's own parent link, recorded here because a run's record
  # named the item's class, its change and its spend and never what those were part of — a run that worked six
  # children of one epic could not say so. It costs no second read: `loop_issue_json` (`lib.sh`) already asks for
  # `parent` beside `issueType`, so this is a field of the answer the screen holds. The read keeps only a number: a
  # tracker with no sub-issues, a candidate with no parent and an answer whose `number` is not a number all leave the
  # field empty, which the record below writes as `null` — the same two shapes `state.sh done` accepts, and neither of
  # them a `tonumber` that fails the record build.
  parent=$(printf '%s' "$issue" | jq -r 'if (.parent.number | type) == "number" then (.parent.number | tostring) else "" end')

  verdict="$queued_verdict"
  reason=""
  evidence=""
  # The bound arm settles the item for its owner and hands it nothing to work, so the branch block below must not read
  # the branch again over it (measured 2026-12-22: it overwrote the bound's reasoned answer with the branch's own).
  rework_settled=""
  request_number=$(printf '%s' "$request_open_within_run" | \
    jq -r --argjson i "$number" '[.[] | select(.issue == $i) | .request // empty] | .[0] // empty' 2>/dev/null || true)
  rework_branch=$(printf '%s' "$rework_within_run" | \
    jq -r --argjson i "$number" '[.[] | select(.issue == $i) | select(.branch != "") | .branch] | .[0] // empty' 2>/dev/null || true)
  rework_paths=$(printf '%s' "$rework_within_run" | \
    jq -r --argjson i "$number" '[.[] | select(.issue == $i) | .paths] | .[0] // empty' 2>/dev/null || true)
  rework_attempts=$(printf '%s' "$rework_within_run" | \
    jq -r --argjson i "$number" '[.[] | select(.issue == $i) | (.attempts // 1)] | .[0] // 0' 2>/dev/null || true)
  case "$rework_attempts" in ''|*[!0-9]*) rework_attempts=0 ;; esac
  # The reservation (#1584): the paths the item's own text names that a live change request already changes. The body
  # is the one reading the screen already paid for, so this costs a grep beside it; the hot set was read once per
  # pass. Empty on a pass with no live request, which leaves the item screened exactly as before.
  reserved_paths=""
  if [ -n "$hot_paths" ]; then
    named_paths=$(printf '%s' "$issue" | jq -r '.body // ""' 2>/dev/null |
      grep -oE '[A-Za-z0-9_.-]+/[A-Za-z0-9_./-]*[A-Za-z0-9_.-]\.(sh|tsv|kt|java|py|md|json|ya?ml|cpp|h|gradle|kts)' 2>/dev/null | sort -u || true)
    if [ -n "$named_paths" ]; then
      reserved_paths=$(printf '%s\n' "$named_paths" | grep -Fxf <(printf '%s\n' "$hot_paths") 2>/dev/null | head -3 | paste -sd' ' - || true)
    fi
    # The item's own branch is not a reservation against it (#1586): the paths the rework's branch changes are the work
    # the item is being offered to continue, and a guard that reads them as another item's leaves the drain with records
    # and no work. Only the *other* live branches reserve.
    if [ -n "$reserved_paths" ] && [ -n "$rework_branch" ]; then
      own_paths=$(awk -F'\t' -v b="$rework_branch" '$1 == b { print $2 }' "$hot_by_branch" 2>/dev/null | sort -u || true)
      if [ -n "$own_paths" ]; then
        reserved_paths=$(printf '%s\n' "$reserved_paths" | tr ' ' '\n' | grep -Fxvf <(printf '%s\n' "$own_paths") 2>/dev/null | head -3 | paste -sd' ' - || true)
      fi
    fi
  fi
  already_escalated=0
  # What makes this item its owner's rather than the run's, named as it actually is: the label an earlier
  # escalation wrote, the hold it left, or both. An item that merely carries a person's hold must not be
  # described as carrying a loop escalation (#183).
  awaiting_decision=0
  awaiting_why=""
  awaiting_label=0
  if [ -n "$decision_verdict" ] &&
     printf '%s' "$labels" | jq -e --arg l "$decision_label" 'any(.[]; .name == $l)' >/dev/null; then
    awaiting_decision=1
    awaiting_label=1
    awaiting_why="$decision_label"
  fi
  # A device item is workable when the project's probe answers for this slot (#1660) **and** the surface it reported
  # serves every category the item carries (#1748), and that has to be decided before the hold is read: this project
  # parks device work on `status/on-hold` beside `agent/needs-device`, so a hold read first would make the probe
  # unreachable for exactly the items it exists for — measured 2026-12-24, when #124 was excluded as `held` while the
  # device it needed was answering the project's own probe.
  device_allowed=0
  if [ -n "$device_status" ] && device_probe_answers && device_surface_serves "$labels"; then
    case ",$(label_values "$labels" agent)," in
      *",${device_agent},"*) device_allowed=1 ;;
    esac
    [ "$status" = "$device_status" ] && device_allowed=1
  fi
  if [ -n "$hold_status" ] && [ "$status" = "$hold_status" ] && [ "$device_allowed" -eq 0 ]; then
    awaiting_decision=1
    awaiting_why="${awaiting_why:+$awaiting_why / }status${separator}${status}"
  fi
  # A container is refused before any other judgement, because no label can make an Epic work: its children carry
  # the work and are selected on their own labels. The verdict is the engine's own word — like `unreadable`, it is
  # not a profile role, because it names no judgement about a value of the project's vocabulary but about the
  # tracker's shape (`guidelines/Backlog.md` §3, capability `issue-backlog`).
  # An item whose change request this run recorded open (`done --landing-state request-open`, issue #1485) is offered
  # to the boundary as its request, not handed to a child again: its work is finished and its branch already carries
  # it. The verdict is the engine's own word, like `unreadable` and `container` — the run's record says it, not the
  # tracker.
  # An item another slot of this engine holds is not offered here (issue #1402; measured 2026-12-23, when #135 and #707 were
  # worked by both slots the same evening and each paid its own cycle for it). The mark a slot writes at `pick` is
  # `agent<sep>slot-<n>`, and it only counts while that slot's lock names a live process: a mark outlives the run that wrote it
  # when that run is killed, and a stale mark must never hold work the loop can do. A run's own item is already in its `held`
  # set, and an item a person holds carries no slot mark at all — their hold is read further down, unchanged.
  other_slot=""
  if [ -n "$labels" ]; then
    other_slot=$(printf '%s' "$labels" | jq -r --arg p "agent${separator}slot-" --arg mine "agent${separator}slot-${LOOP_SLOT:-1}" '
      [ .[] | .name | select(startswith($p)) | select(. != $mine) ] | .[0] // ""' 2>/dev/null || true)
  fi
  if [ -n "$other_slot" ]; then
    other_n=${other_slot##*-}
    other_lock="$(dirname "$LOOP_STATE_FILE")/lock"
    case "$other_n" in ''|1|*[!0-9]*) ;; *) other_lock="$other_lock-$other_n" ;; esac
    other_owner=$(cat "$other_lock/owner" 2>/dev/null || true)
    case "$other_owner" in
      ''|*[!0-9]*) other_slot="" ;;
      *) kill -0 "$other_owner" 2>/dev/null || other_slot="" ;;
    esac
  fi
  # Whether a live run holds this item (issue #1773): the loop's own per-item mark, or this run's own record. A
  # `status/in-flight` marker a person wrote carries neither once the change behind it is gone, so the pre-screen
  # holds the item only on a live claim — and it never removes the person's marker.
  claimed_live=0
  if [ -n "$in_progress_label" ] && [ -n "$labels" ] &&
     printf '%s' "$labels" | jq -e --arg l "$in_progress_label" 'any(.[]; .name == $l)' >/dev/null 2>&1; then
    claimed_live=1
  fi
  if [ "$claimed_live" -eq 0 ] &&
     printf '%s' "$inflight_within_run" | jq -e --argjson n "$number" 'index($n) != null' >/dev/null 2>&1; then
    claimed_live=1
  fi
  if [ -n "$other_slot" ]; then
    verdict="$held_verdict"
    reason="another slot of this engine holds this item ($other_slot) — it is that run's work until its own exit clears the mark"
    evidence="$other_slot"
  elif [ -n "$rework_branch" ] && [ "$gh_state" != "CLOSED" ] && [ "$rework_attempts" -ge "$rework_bound" ]; then
    # The bound (#1584): a conflict this branch already cost the run twice is not a third attempt. Each rework is a whole
    # item cycle — a worker turn, a gate, a push — and a rebase that cannot be resolved comes back at every boundary
    # pass, so an unbounded retry spends the run on one branch. The item goes to its owner with the paths named, as a
    # question a person can answer, and the paths are what makes it answerable: "resolve by hand" or "abandon the
    # attempt". A hold the item already carried is unchanged by this arm, and the pin still leads every other item.
    verdict="$decision_verdict"
    reason="the attempt on ${rework_branch} has already been reworked ${rework_attempts} times in this run — the conflict is not one a worker resolves, and the paths it refused over are named for a person"
    evidence="branch ${rework_branch}${rework_paths:+ · ${rework_paths}} · ${rework_attempts} attempt(s), bound ${rework_bound}"
    awaiting_decision=1
    awaiting_why="${awaiting_why:+$awaiting_why / }${decision_label}"
    awaiting_label=1
    # The branch is not offered as work: this arm's whole point is that the item stops being offered as a rework.
    rework_branch=""
    rework_settled=1
  elif [ -n "$rework_branch" ] && [ "$gh_state" != "CLOSED" ]; then
    # The item owns a request that no longer takes the base (#1586): the boundary recorded the branch and the paths, so
    # the item is offered as *work* that continues that attempt — not as the waiting request, whose check would never
    # finish, and not as the owner's decision, because "continue" is what this verdict already does by itself. A hold
    # the item carries still outranks it: the awaiting-decision clause below is the one that turns a verdict into the
    # owner's, and it runs after this arm exactly as it does for every other item.
    reason="the item's change request no longer takes the base — the attempt is continued on ${rework_branch} and the conflict is the worker's first turn"
    evidence="branch ${rework_branch}${rework_paths:+ · ${rework_paths}}"
    # The decision label an earlier block wrote is superseded by a conflict the run can now read a path for (#1586):
    # the question that label asks is "continue or abandon", and continuing is exactly what this arm does. Keeping it
    # would leave every request the old behaviour escalated waiting for an answer nobody owes.
    awaiting_decision=0
    awaiting_label=0
    awaiting_why=""
  elif [ -n "$request_number" ]; then
    verdict="request-open"
    reason="the run recorded this item's change request #${request_number} as open — the request is offered to the boundary and the item is not worked again"
    evidence="request #${request_number} (landed: request-open)"
  elif [ -n "$reserved_paths" ]; then
    # A path this item names is one a live change request already changes (#1584): two items over one file cannot both
    # land, so starting this one buys a second unmergeable request. It is deferred, never parked — the pin still leads,
    # the labels are untouched, and the item is offered again the moment that branch lands or closes.
    verdict="$deferred_verdict"
    reason="the item names a path a live change request already changes — starting it would land a request the forge cannot take"
    evidence="${reserved_paths}"
  elif [ -n "$container_type" ] && [ "$issue_type" = "$container_type" ]; then
    verdict="$container_verdict"
    reason="the item's issue type is '$issue_type', which this project declares a container — its children carry the work, so nothing is worked here"
  elif printf '%s\n' "$issue_body" | grep -qiE '^[[:space:]#*]*container[[:space:]]*([-—:]|$)|into a split|split into'; then
    # A container that says so in its own words is not work either (issue #1883). The type is the tracker's
    # classification and the cheapest reading, but not the only one: three items that opened "## Container —
    # split into children" carried `class/bug`, so the type arm above passed them and the screen handed a split
    # statement to a worker that could only fail on it. This reads the sentence the owner wrote, which is what
    # the item actually is, and the item keeps its type — the verdict is a statement about the work, not a relabel.
    verdict="$container_verdict"
    reason="the item says it is a container in its own words — its children carry the work, so nothing is worked here (issue #1883)"
  elif [ -n "$named_task_change" ] && [ -d "$named_task_dir/$named_task_change" ] &&
       [ -n "$named_task_owner" ] && [ "$named_task_owner" != "$number" ]; then
    # A task of a change the tree already holds is not an item of its own (issue #1883). The change is the plan and
    # it carries the row; working the item instead of the change produces a second plan beside the first, which the
    # forge then cannot merge with either. Deferred, not parked: the arm stops firing the moment the change is
    # archived, because `$named_task_dir` is the live family and an archived change is not in it. The owning item
    # (`x-issue`) keeps its place in the queue, because that item *is* the plan.
    verdict="$deferred_verdict"
    reason="the item is $(if [ -n "$named_task_number" ]; then printf 'task %s of' "$named_task_number"; else printf 'a task of'; fi) the live change '$named_task_change', which belongs to #$named_task_owner — the change is worked as a whole, so this item waits for it to land (issue #1883)"
    evidence="$named_task_dir/$named_task_change/.openspec.yaml: x-issue $named_task_owner"
  elif [ -n "$parent" ] && [ "$epic_wip" -gt 0 ] && [ "$epic_in_flight_count" -ge "$epic_wip" ] &&
       ! printf ' %s ' "$epic_in_flight" | grep -q " $parent "; then
    # Work scatters when every boundary opens a new epic: a task whose epic is one close from done loses to a fresh
    # one every time, because the ranking knows the task's band and not its epic's progress. So a task in an epic this
    # run has not touched waits while it already holds `LOOP_EPIC_WIP` epics open. Deferred, not parked: the moment one
    # of them closes, its epic leaves the set and this task is offered again.
    verdict="$deferred_verdict"
    reason="this run already holds $epic_in_flight_count epic(s) in flight (#$epic_in_flight) — a task in epic #$parent waits until one of them closes, so work finishes instead of scattering (LOOP_EPIC_WIP=$epic_wip)"
    evidence="epic #$parent"
  elif ! printf '%s\n' "$allowed_authors" | grep -qxF "$author"; then
    # The label alone would be self-served: the author term of the gate is the other half (change 1, D2).
    verdict="author-not-allowlisted"
    reason="author '$author' is not on the profile's allowlist"
  elif is_refused_class "$class"; then
    # The verdict names the judgement, not a value of the profile's class namespace (issue #1030): the class that
    # was refused is what the reason names, and a verdict spelling `feature` logged a refused improvement as a
    # refused feature — a project value this engine may not carry.
    verdict="class-refused"
    reason="class${separator}${class} is not worked by this loop"
  # The item is held only on a live claim (issue #1773): a bare `status/in-flight` marker — a person's, with no run
  # behind it — does not exclude the item. The item's change being gone, it screens normally, and the run names the
  # stale marker below; the marker itself is never written or removed here.
  elif [ "$status" = "$inflight_status" ] && [ -n "$inflight_status" ] && [ "$claimed_live" -eq 1 ]; then
    verdict="$inflight_status"
    reason="status${separator}${status} — another change already holds it"
  elif [ "$gh_state" = "CLOSED" ] || is_settled_status "$status"; then
    # The closed half of this guard covers the item closed between the list and this read: `list.sh --eligible-only`
    # filters `CLOSED` out of the query itself (2026-10-27), so a closed item is normally never a candidate.
    condition="${status:-closed}"
    verdict="settled"
    reason="the item is already ${condition} — nothing is left for this loop to work"
  elif [ "$status" = "$device_status" ] && [ -n "$device_status" ] && [ "$device_allowed" -eq 0 ]; then
    # A device is a fact, and the project's probe is the only thing that may answer it (#1660): the profile declares
    # the command and this script reads its exit status alone. The probe answering means the item is host work like
    # any other and keeps the verdict it already has — the run works it, and the device's identity becomes its
    # evidence. No probe declared, a probe that is not there, or a probe that refuses leaves the pre-#1660 behaviour:
    # the item is the device verdict, recorded, and no child is spent on it.
    verdict="$device_agent"
    reason="status${separator}${status} — the remaining evidence needs a device attached to the host"
    [ -z "${device_probe_reason:-}" ] || evidence="$device_probe_reason"
  fi

  # A `status/in-flight` marker with no live claim is a person's and is not a hold (issue #1773): the item screens
  # normally, and the run names the marker in its own log so a person can see which item the loop walked past. The
  # marker is never written or removed here — a label the loop did not write is not the loop's to clear.
  if [ "$status" = "$inflight_status" ] && [ -n "$inflight_status" ] && [ "$claimed_live" -eq 0 ] &&
     [ "$verdict" != "$inflight_status" ]; then
    printf 'pre-screen: #%s carries %s, but no live run holds it — the marker is a person'\''s and does not exclude the item\n' \
      "$number" "status${separator}${status}" >&2
  fi

  # A device item the probe allowed keeps its queued verdict, and its record names the device that answered (#1660):
  # the worker's proof is the screenshot and the log that device produced, so which device it was b
  # the verdict rather than only in the run log.
  if [ "$verdict" = "$queued_verdict" ] && [ "$device_allowed" -eq 1 ] && [ -n "${device_probe_reason:-}" ]; then
    evidence="$device_probe_reason"
  fi

  # The opt-in is the author's, so it is read and never written: a candidate without it is excluded rather
  # than authorised by the loop (change 1, D2; D6). This is the one read-side mention of the authorisation
  # label in `tools/loop/`. The branch is a guard, not a filter: today `list.sh --eligible-only` already
  # drops an unauthorised item, so it cannot fire — and it stays because the loop must not depend on the
  # tooling's filter for its own invariant that it never works what nobody authorised. If that filter ever
  # widens, this is where the loop refuses instead of working an item.
  if [ "$verdict" = "$queued_verdict" ] &&
     ! printf '%s' "$labels" | jq -e --arg l "$LOOP_AUTHORISATION_LABEL" 'any(.[]; .name == $l)' >/dev/null; then
    verdict="missing-authorisation"
    reason="the item does not carry ${LOOP_AUTHORISATION_LABEL} — the opt-in is the author's, not the run's"
  fi

  # What must land before this item (#919, #913), read before the change-readiness gate: an item whose predecessor
  # has not landed is not work, whatever its change says, and the verdict states the predecessor so the next run
  # re-reads the same edge. It is asked before the branch rule as well — an attempt on an item that cannot be worked
  # yet is not an adoption. No label is written for this verdict: the edge it was read from is already visible on the
  # tracker (the refusal-label rule of #163 covers the states a tracker shows nowhere), so landing the predecessor
  # unblocks the item with no write of ours.
  if [ "$verdict" = "$queued_verdict" ] && [ -n "$blocked_verdict" ]; then
    blocked=$(blocked_by_of "$issue" "$number" "$body" "$blocked_within_run")
    if [ -n "$blocked" ]; then
      blocker_source=${blocked%%$'\t'*}
      blocker=${blocked#*$'\t'}
      verdict="${blocked_verdict}:#${blocker}"
      if [ "$blocker_source" = "run" ]; then
        reason="this run recorded #${blocker} blocked in the same change, and its prerequisite never landed — the candidate is not started until that change is worked again"
        evidence="run-blocked:#${blocker}"
      else
        reason="the tracker holds this item blocked by #${blocker}, which is not closed — the predecessor lands first, and the edge clears itself when it does"
        evidence="blockedBy:#${blocker}"
      fi
    fi
  fi

  # The item's own number claimed twice (#931): refused here, before a branch is cut, naming the directories the
  # check found. It sits before the shape block because it reads neither the item's shape nor the change it names —
  # two tier-A items for one number collide exactly as a tier-B pair does, which is what #928 was.
  if [ "$verdict" = "$queued_verdict" ] && [ -n "$issue_collisions" ]; then
    collision=$(printf '%s\n' "$issue_collisions" | grep -m1 -F "name one issue (#${number})" || true)
    if [ -n "$collision" ]; then
      detail="${collision#'::error::'}"
      verdict="change-not-ready"
      reason="two open changes name issue #${number} — one item, two changes, and the archive of the second makes the first unarchivable; ${detail}"
      evidence="${detail%% name one issue*}"
      # One comment per collision, not one per run, and keyed on the check's own finding: this is a refusal the
      # item cannot escape by itself (#163), so it leaves a trace the next session reads before it plans.
      if [ "$write" -eq 1 ]; then
        already=$(loop_issue_json "$number" --comments 2>/dev/null |
          jq -r '[.comments[]? | .body // ""] | join("\n")' 2>/dev/null || true)
        case "$already" in
          *"$detail"*) ;;
          *) printf '%s\t%s\n' "$number" "$(jq -c -n --arg b "$reason
the item is left open and no child was started: archive one of the two changes, or give the second its own item, and it is selected again" '$b')" >> "$comment_writes" ;;
        esac
      fi
    fi
  fi

  # ── the shape the item was filed in, and the change it names (`finding-shape-at-filing`, this change) ────────
  # A tier-A item is worked exactly as before: its plan is the worker's own. A tier-B item names a change the tree
  # already holds, and two facts about it are script-decidable before anything is started — the directory is there,
  # and the profile's readiness checker still reports `ok` for it. Either failing is a refusal, not a hold: the
  # checker's own verdict line goes onto the item and the run starts no child. Both reads are of the *source* tree,
  # before any worktree is cut, which is where the run will copy the change from.
  # The repair step (issue #1737): a kept patch restores the change documents the live directory lost, before the
  # readiness check below reads the directory and refuses it as unreadable.
  if [ "$verdict" = "$queued_verdict" ] && [ "$write" -eq 1 ]; then
    bash "$LOOP_DIR/worktree.sh" repair "$number" "$(issues_change_of "$body")" || true
  fi

  if [ "$verdict" = "$queued_verdict" ] && [ "$(issues_tier_of "$body" | tr '[:upper:]' '[:lower:]')" = "b" ]; then
    named_change=$(issues_change_of "$body")
    changes_family=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
    changes_family="${changes_family:-openspec/changes}"
    change_refusal=""
    if [ -z "$named_change" ]; then
      change_refusal="LOOP-CHANGE-READY: refused change-unreadable — the item records tier: b and names no change, so there is no directory to hand a worker"
    elif ! printf '%s' "$named_change" | grep -qE '^[A-Za-z0-9][A-Za-z0-9._-]*$'; then
      change_refusal="LOOP-CHANGE-READY: refused change-unreadable=$named_change — a change is named by one directory name, not by a path"
    elif [ ! -d "$LOOP_ROOT/$changes_family/$named_change" ]; then
      # The change may have been *archived* instead of never written (#1642): an item whose change shipped through another
      # item's landing names a directory the tree no longer holds, and refusing it as `change-unreadable` made it a
      # permanent candidate that could never start — measured 2026-12-23, when #1642 came back at every pass for a
      # requirement that was already in `openspec/specs/`. The archive is the record that the change landed, so the item
      # is settled, not refused: `settled` is the verdict the run already gives an item whose work is done.
      archived_change=$(find "$LOOP_ROOT/$changes_family/archive" -maxdepth 2 -type d -name "*-$named_change" 2>/dev/null | sort | tail -1)
      if [ -n "$archived_change" ]; then
        verdict="settled"
        reason="the change $named_change is archived (${archived_change#"$LOOP_ROOT"/}) — it shipped, so nothing is left for this loop to work"
        evidence="${archived_change#"$LOOP_ROOT"/}"
      else
        change_refusal="LOOP-CHANGE-READY: refused change-unreadable=$changes_family/$named_change — the tree holds no such change directory, and no archived change of that name either"
      fi
    # …and a directory the tree does hold whose declaration answers no item is refused rather than handed to a worker
    # (issue #1453): `x-issue: none` is what a change carries when it shipped without an item, so a child spent on it
    # would be work no number owns. The two arms are siblings because they answer the two states a missing item leaves
    # a change in — not in the tree at all, or in it and not answerable.
    elif [ -f "$LOOP_ROOT/$changes_family/$named_change/.openspec.yaml" ] &&
         [ "$(sed -n 's/^x-issue:[[:space:]]*//p' "$LOOP_ROOT/$changes_family/$named_change/.openspec.yaml" | head -1 | tr -d "\"' \t")" = "none" ]; then
      change_refusal="LOOP-CHANGE-READY: refused change-unreadable=$changes_family/$named_change/.openspec.yaml — the change declares x-issue: none, so it owes no item and cannot answer #$number"
    else
      readiness_gate=$(jq -r '.checks.changeReady // ""' "$profile" 2>/dev/null | head -1)
      readiness_line=""
      if [ -z "$readiness_gate" ]; then
        change_refusal="LOOP-CHANGE-READY: refused gate-not-configured — the profile declares no checks.changeReady, so this project has no readiness check to run"
      else
        case "$readiness_gate" in
          /*) readiness_gate_path="$readiness_gate" ;;
          *) readiness_gate_path="$LOOP_ROOT/$readiness_gate" ;;
        esac
        if [ ! -f "$readiness_gate_path" ]; then
          change_refusal="LOOP-CHANGE-READY: refused gate-not-configured — checks.changeReady names $readiness_gate and no file is there"
        else
          readiness_out=$(bash "$readiness_gate_path" "$LOOP_ROOT/$changes_family/$named_change" 2>&1)
          readiness_status=$?
          readiness_line=$(printf '%s\n' "$readiness_out" | grep -m1 '^LOOP-CHANGE-READY:' || true)
          if [ "$readiness_status" -ne 0 ] || [ -z "$readiness_line" ] || [ "${readiness_line##*: }" != "ok" ]; then
            change_refusal="${readiness_line:-LOOP-CHANGE-READY: refused change-unreadable=$changes_family/$named_change — the check at $readiness_gate printed no verdict line}"
          fi
        fi
      fi
    fi
    if [ -n "$change_refusal" ]; then
      verdict="change-not-ready"
      reason="the change this item names is not ready to be worked unattended — $change_refusal"
      evidence="$changes_family${named_change:+/$named_change}"
      if [ "$write" -eq 1 ]; then
        # One comment per refusal, not one per run: the checker's own line is the key, so a second run that finds
        # the change still unready says nothing it has already said on the item.
        already=$(loop_issue_json "$number" --comments 2>/dev/null |
          jq -r '[.comments[]? | .body // ""] | join("\n")' 2>/dev/null || true)
        case "$already" in
          *"$change_refusal"*) ;;
          *) comment_body="$change_refusal
the item is left open and no child was started: shape $changes_family/${named_change:-<the change>} until the readiness check reports 'ok', and it is selected again"
             printf '%s\t%s\n' "$number" "$(jq -c -n --arg b "$comment_body" '$b')" >> "$comment_writes" ;;
        esac
      fi
    fi
  fi

  # A previous attempt's branch is the one rejection the tracker cannot state, so it is asked of git — and
  # asked before the citation sensor, because it names a decision for a person rather than a repair. The
  # verdict is a value of the profile's vocabulary, read here as the device verdict is (D16).
  #
  # What the branch *carries* decides the verdict (#232). A finished attempt — one archived change of its own
  # plus a green verification, with its last review round answered by a pass — is a question for its owner
  # (#176, #185); so is one whose last round was announced and never answered, or refused (#262). A **blocked**
  # attempt, and one whose reviewer's refusal the run's own bound cut the rework of (#788), carry no verdict of
  # their own: nothing on them states a question a person could answer, and `start-item` keeps their commits by
  # renaming the branch aside, so the item is queued as work. Before this, any commit parked the item forever —
  # measured on #230, whose branch held an unmerged fix and whose refusal named an unrelated change (issue #232).
  #
  # It is asked before the awaiting-decision clause as well, and that ordering is load-bearing: an item the run
  # escalated *and* whose branch carries a finished attempt is the one #176 exists to adopt, and the branch is
  # the evidence `adopt_finished_exclusions` reads. An escalated item whose branch is unadoptable records the
  # branch too — `adopt-item` refuses it on its own inputs and the refusal is printed.
  # The branch is asked of an escalated item too (issue #176, case `prescreen#escalatedItemKeepsItsBranchAsEvidence`):
  # the question a person was asked is not the answer to "which work does this item have", and an escalated item whose
  # branch carries a finished attempt is the one shape the adoption path reads the branch from. Measured 2026-12-22: the
  # guard below skipped the branch block for every escalated item, so its evidence was the label and never the branch.
  if { [ "$verdict" = "$queued_verdict" ] || [ "$awaiting_decision" -eq 1 ]; } && [ -z "$rework_branch" ] && \
     [ -z "$rework_settled" ]; then
    attempt_branch=$(previous_attempt_branch_of "$number")
    if [ -n "$attempt_branch" ]; then
      # A branch this run cannot classify is treated as the owner's, never as work: the failure mode of a
      # misread is a discarded attempt, and that is the one thing the branch rule exists to prevent.
      attempt_state=$(bash "$LOOP_DIR/worktree.sh" branch-state "$number" "$attempt_branch" 2>/dev/null | cut -f1)
      case "$attempt_state" in
        unfinished|interrupted|rework-cut)
          # A stated question outranks the branch (#110, #193): an item that already awaits a decision is its
          # owner's, and a blocked attempt beside that question is more of the same item's evidence, not a
          # licence to work it again. Only the item nobody asked about is work.
          if [ "$awaiting_decision" -eq 1 ]; then
            verdict="$decision_verdict"
            if [ "$attempt_state" = "rework-cut" ]; then
              reason="the item awaits a decision (${awaiting_why}) — a refusal whose rework the run ended at a bound is on its branch too, so the question its owner was asked still decides"
            else
              reason="the item awaits a decision (${awaiting_why}) — a blocked attempt's branch is on it too, so the question its owner was asked still decides"
            fi
            [ "$awaiting_label" -eq 1 ] && already_escalated=1
          elif [ "$attempt_state" = "rework-cut" ]; then
            # The reviewer refused, and the run's own bound ended the rework of that refusal (issue #788): the
            # branch holds a phase and not a verdict, so it states no question a person could answer, and the
            # item is work the run resumes on the branch it sets aside.
            reason="branch $attempt_branch carries a refusal whose rework the run's own bound ended — no reviewer graded that phase, so the run sets the branch aside at the start and works the item"
          else
            reason="branch $attempt_branch carries a blocked attempt — no archived change of its own, so the run sets the branch aside at the start and works the item"
          fi
          evidence="$attempt_branch"
          ;;
        *)
          if [ "$attempt_state" = "adoptable" ]; then
            # A fast-forward the run adopts in the same pass (#1135): the label already suppresses a second escalation
            # comment, and the branch is new evidence rather than a new decision. It is still *recorded* as the branch
            # shape — an exclusion carrying the branch — because that is the row `adopt_finished_exclusions` merges and
            # the run's start reads; leaving the verdict at `eligible` queued the item instead and the branch became
            # invisible to the adoption path (measured 2026-12-22, case `prescreen#anAheadBranchIsWorkNotAQuestion`).
            verdict="$decision_verdict"
            reason="branch $attempt_branch is ahead of the run's base and not behind it — a fast-forward the run adopts in this run, so the question that was answered is not asked again"
            evidence="$attempt_branch"
            already_escalated=1
          else
            # An answer the owner already gave is the item's next phase, not a second question (#847): the attempt's
            # commits are kept under a leftover name and the item is worked again — the shape a blocked attempt's
            # branch already gets (#232). It is read first, because it decides what happens to the branch.
            attempt_head=$(git -C "$LOOP_ROOT" rev-parse --short=12 "refs/heads/$attempt_branch" 2>/dev/null)
            answered=""
            leftover=""
            if [ "$write" -eq 1 ] && [ "$attempt_state" != "adoptable" ]; then
              answered=$(branch_question_answered "$number" "$attempt_branch" "$attempt_head")
              [ -z "$answered" ] ||
                leftover=$(bash "$LOOP_DIR/worktree.sh" set-aside "$number" "$attempt_branch" | tail -1)
            fi
            if [ -n "$leftover" ]; then
              reason="the owner answered the question $attempt_branch states — its commits are kept under $leftover and the item is worked again on its own branch"
              evidence="$attempt_branch"
            else
              # An attempt of the item's own that the base does not take is the item's work (#1588, the owner's rule of
              # 2026-12-21): the run ranked the item for that branch, the start continues it, and asking "shall it
              # continue" costs a whole item cycle while answering itself — measured on #1516, escalated three times
              # for one branch with nothing done to it. The row names the branch, and the start reads the repository
              # too, so a title that changed since the branch was cut cannot matter.
              rework_branch="$attempt_branch"
              reason="branch $attempt_branch carries the item's own attempt ($attempt_state) — the run continues it on that branch and the worker's first turn is to make it landable"
              evidence="$attempt_branch"
              awaiting_decision=0
              awaiting_label=0
              awaiting_why=""
            fi
          fi
          ;;
      esac
    fi
  fi

  # The citation sensor reports; it no longer refuses (#281). A token no file, no submodule and no generated
  # artefact accounts for has several legitimate causes the class vocabulary cannot tell apart — a path the
  # change itself creates, a deleted path the body says was deleted, a run's own artefact — so the refusal that
  # read every one of them as a lost citation cost 35 items their place in the queue, 18 of them for a citation
  # that was no longer stale at all. The absent token is named in the item's record for a reader, and the item
  # stays eligible.
  # The symbol sensor below is evidence, not a verdict: it sets the record's `evidence` to whether a cited
  # `File.kt:Symbol` names a declaration in that file, and it assigns no verdict — it never refused an item.
  absent_citation=""
  if [ "$sensor" -eq 1 ]; then
    absent_citation=$(stale_citations_of "$title" "$body" | head -1)
  fi
  if [ "$verdict" = "$queued_verdict" ] && [ "$sensor" -eq 1 ]; then
    for symbol in $(cited_symbols_of "$title" "$body"); do
      p="${symbol%%:*}"
      s="${symbol#*:}"
      if ! git -C "$LOOP_ROOT" grep -qn -- "$s" -- "$p" 2>/dev/null; then
        evidence="'$symbol' names no declaration in $p"
        break
      fi
      evidence="$symbol resolves"
    done
  fi

  # An item that already awaits a decision is its owner's until a person answers it: re-deriving the same
  # conclusion spends the very budget the decision cap protects, and #110 was escalated three times with one
  # conclusion (#183). The branch rule above speaks first, and that ordering is the point — a branch carrying a
  # finished attempt is an adoption, cheaper than a decision.
  #
  # A hold is **not** a decision (#193): the state is written by the worker's skip verdict, by the device
  # verdict and by a person by hand, and each of those states no question at all. Only the decision label — the
  # one an escalation writes — makes an item a
  # decision; a hold without it is reported as what it is, so it is visible on the tracker and stops consuming
  # the decision cap, which counts the items a person can actually answer.
  #
  # `alreadyEscalated` is the *label*'s fact, not the hold's: an item escalated by a worker keeps its comment
  # and is not escalated a second time (#183).
  if [ "$verdict" = "$queued_verdict" ] && [ "$awaiting_decision" -eq 1 ]; then
    if [ "$awaiting_label" -eq 1 ]; then
      verdict="$decision_verdict"
      reason="the item awaits a decision (${awaiting_why}) — left to its owner until a person answers it"
      evidence="$decision_label"
      already_escalated=1
    else
      verdict="$held_verdict"
      reason="the item is on hold with no recorded decision (status${separator}${hold_status}) — nobody has stated a question for it, so it is neither work nor a decision this run may take"
      evidence="status${separator}${hold_status}"
      # …and a hold carrying the shaping label is the loop's own request to split the item, so the evidence names it
      # and the report can raise the request beside the decisions (#1067); a bare hold's evidence reads as it did.
      if [ -n "$shaping_label" ] &&
         printf '%s' "$labels" | jq -e --arg l "$shaping_label" 'any(.[]; .name == $l)' >/dev/null; then
        evidence="$evidence + $shaping_label"
      fi
      already_escalated=0
    fi
  fi

  # An item is one window by the reads it needs (issue #1311). The measurement it rests on is the archive's 383
  # finished items: reads separate a done item from every cut class at about 45 — done 44.6, worker cut 72.2,
  # reviewer cut 96.9, no-bound cut 121.9 — and the duplication rate is ~50 % in every group, done items included,
  # so the total is the discriminator and duplication is a constant tax. Nothing in the tree read that total, so the
  # loop was handed items that needed three times a one-window item's reads and no rule said so.
  #
  # The figure is the cost clause a filed finding carries (`- **Reads**: <n>`, `guidelines/Backlog.md` §4). An item
  # that records none is **worked** and named unpriced: a rule that refused the absence would refuse every item
  # filed before this one, which is the mistake the price clause already avoided once.
  unpriced=0
  if [ "$verdict" = "$queued_verdict" ]; then
    reads=$(printf '%s\n' "$body" | sed -n 's/^- \*\*Reads\*\*: *\([0-9][0-9]*\).*/\1/p' | head -1)
    case "$reads" in
      '')
        unpriced=1
        ;;
      *)
        if [ "$reads_max" -gt 0 ] && [ "$reads" -gt "$reads_max" ]; then
          verdict="$too_wide_verdict"
          reason="too-wide: it needs $reads reads against a window of $reads_max (LOOP_ITEM_READS_MAX) — the window is one item's whole work, and an item past it is sliced before it is worked"
          evidence="reads:$reads > LOOP_ITEM_READS_MAX:$reads_max"
        fi
        ;;
    esac
  fi

  # A fix that must land inside the submodule is the one question a script can settle before a child spends a
  # phase on it (#254): the loop may neither commit nor push there, so the item is its owner's, and the verdict is
  # the profile's decision value — no new label, and the same state the run reached minutes later from a worker
  # report. It is asked of the claim the author writes and not of the item's vocabulary (issue #314), and it is
  # asked after the awaiting-decision clauses and not before: a hold or an earlier escalation has
  # already stated what the item is, and a second verdict would escalate it twice.
  if [ "$verdict" = "$queued_verdict" ] && states_the_fix_lands_in_the_submodule "$title" "$body"; then
    verdict="$decision_verdict"
    reason="the fix has to be committed inside ${submodule_path}, where this run may neither commit nor push — a person lands the patch there and the gitlink bump that follows"
    evidence="$submodule_path"
  fi

  # The work an item has already begun is ranked like a pin and never like a verdict (issue #1541): it leads an item
  # nobody has started, and it excludes nothing, changes no verdict and writes no label.
  begun=0
  if [ "$verdict" = "$queued_verdict" ] && [ -n "$(begun_branch_of "$number")" ]; then begun=1; fi

  # The refusal leaves its trace in the tracker (expectation of #163). Only the verdicts the item cannot
  # escape by itself are written: `in-flight` clears when the other change closes, `needs-device` and
  # `needs-decision` already have a label write of their own (`labels.sh`), and the author's own label is
  # read and never written, so an item excluded for it is already visible as un-authorised.
  if [ "$write" -eq 1 ] && [ -n "$refusal_labels" ]; then
    refusal_label=""
    case "$verdict" in
      class-refused) refusal_label="agent${separator}${refusal_feature}" ;;
      settled) refusal_label="agent${separator}${refusal_settled}" ;;
    esac
    if [ "$verdict" = "$queued_verdict" ]; then
      # The verdict changed: the refusal labels a previous run wrote are no longer true of this item.
      for stale_label in $refusal_labels; do
        if printf '%s' "$labels" | jq -e --arg l "$stale_label" 'any(.[]; .name == $l)' >/dev/null; then
          printf '%s\t%s\n' "$number" "clear-${stale_label##*${separator}excluded-}" >> "$label_writes"
        fi
      done
    elif [ -n "$refusal_label" ] &&
         ! printf '%s' "$labels" | jq -e --arg l "$refusal_label" 'any(.[]; .name == $l)' >/dev/null; then
      printf '%s\t%s\n' "$number" "exclude-${refusal_label##*${separator}excluded-}" >> "$label_writes"
    fi
  fi

  # The gate's judgement half is NOT decided here, and saying so is part of the output (D6).
  record=$(jq -n --argjson issue "$number" --arg title "$title" --arg class "$class" \
    --arg category "$category" --arg status "$status" --arg author "$author" --arg band "$band" \
    --arg verdict "$verdict" --arg reason "$reason" --arg evidence "$evidence" \
    --arg absent "$absent_citation" --arg parent "$parent" --arg request "$request_number" \
    --arg rework "${rework_branch:-}" \
    --argjson escalated "$([ "$already_escalated" -eq 1 ] && printf true || printf false)" \
    --argjson pinned "$([ "$pinned" -eq 1 ] && printf true || printf false)" \
    --argjson begun "$([ "$begun" -eq 1 ] && printf true || printf false)" \
    --argjson unpriced "$([ "$unpriced" -eq 1 ] && printf true || printf false)" '
    {issue:$issue, title:$title, class:$class, category:$category, status:$status, author:$author,
     band:(if $band == "" then null else $band end),
     verdict:$verdict, reason:$reason, evidence:$evidence, absentCitation:$absent, rank:null, alreadyEscalated:$escalated,
     pinned:$pinned, begun:$begun, unpriced:$unpriced,
     parent:(if $parent == "" then null else ($parent | tonumber) end),
     request:(if $request == "" then null else ($request | tonumber) end),
     rework:(if $rework == "" then null else $rework end),
     gates:{oneRootCause:"pending", oneFix:"pending", falsifiable:"pending", oneCapability:"pending"}}')
  records=$(printf '%s' "$records" | jq -c --argjson r "$record" '. + [$r]')
done

# ── the container as a unit (#938) ────────────────────────────────────────────────────────────────────────────
# The screen refuses a container (`container`) and refuses each child that awaits a decision (`needs-decision`), and
# nothing joined the two: a child of a container the run cannot advance was handed a slot it could not return.
# Measured on the run of 2026-11-15T19:32:41Z — `epic #895: 0 of 2 children closed · 27.4 Mtok · 28 m 11 s · epic
# #906: 0 of 1 child closed · 23.9 Mtok · 47 m 50 s` — 51.3 of the run's 175.0 Mtok (29 %) bought no close.
#
# Two facts make a container unadvanceable, and each is read from an answer this screen already holds: every child it
# saw is excluded with the decision verdict (the tracker's labels), or this run recorded a child of it cut at a bound
# (the run's own record). The verdict is the engine's own word, like `container` and `unreadable`: it names no
# judgement about a value of the project's vocabulary but about the shape of an epic's work, so it writes no label
# and reaches no other verdict's branch. It names what it waits for and is cleared by no write of ours — the decision
# arm when the label it names is gone, the bound arm with the run that recorded the cut.
records=$(printf '%s' "$records" | jq -c --argjson cut "$cut_within_run" --arg queued "$queued_verdict" \
  --arg decision "$decision_verdict" '
  def kin($epic; $self): map(select(.parent != null and ((.parent | tostring) == $epic) and .issue != $self));
  . as $all
  | map(
      if .verdict != $queued or .parent == null then .
      else
        ("\(.parent)") as $epic
        | (.issue) as $self
        | ($all | kin($epic; $self)) as $kin
        | ([$cut[] | select((.parent | tostring) == $epic)] | first) as $cutChild
        | ($kin | map(select(.verdict == $decision))) as $awaiting
        | ($kin | map(select(.verdict == $queued))) as $workable
        | if $cutChild != null then
            .verdict = "epic-stalled"
            | .evidence = "#\($epic)"
            | .reason = "the epic #\($epic) spent its slot this run and a bound ended it — #\($cutChild.issue) was cut at \(if ($cutChild.boundKey // "") == "" then "its bound" else "\($cutChild.boundKey)=\($cutChild.boundValue)" end) — so nothing of the epic closes in this run and it takes no further slot"
          elif (($awaiting | length) > 0) and (($workable | length) == 0) then
            .verdict = "epic-stalled"
            | .evidence = "#\($epic)"
            | .reason = "the epic #\($epic) cannot advance while \(if ($awaiting | length) == 1 then "its remaining child awaits" else "its remaining children await" end) a decision (#\(($awaiting | map(.issue | tostring) | join(", #")))) — nothing of the epic is worked until \(if ($awaiting | length) == 1 then "that decision is" else "those decisions are" end) answered"
          else . end
      end)
')

ranked=$(printf '%s' "$records" | jq -c --argjson worked "$(printf '%s\n' "$worked_classes" | jq -R . | jq -sc .)" \
  --argjson leading "$(printf '%s\n' "$priority_categories" | jq -R . | jq -sc .)" \
  --argjson leadingClasses "$(printf '%s\n' "$priority_classes" | jq -R . | jq -sc .)" \
  --argjson every "$priority_every" \
  --argjson bandOrder "$band_order_json" '
  def class_rank($w): (.class as $c | ($w | index($c)) // ($w | length));
  def cat_rank($l): (.category as $c | ($l | index($c)) // ($l | length));
  def in_list($l): (. as $v | ($l | index($v)) != null);
  def band_rank($b): (.band as $v | ($b | index($v)) // ($b | length));
  def ladder($q):
    ($q | map(select((cat_rank($leading) < ($leading | length)) and (.class | in_list($leadingClasses))))) as $leadingItems
    | ($q | map(select((cat_rank($leading) < ($leading | length)) and ((.class | in_list($leadingClasses)) | not)))) as $mixedItems
    | ($q | map(select(cat_rank($leading) >= ($leading | length)))) as $restItems
    | ($leadingItems | sort_by([class_rank($worked), .issue])) as $lead
    | ($mixedItems | sort_by([class_rank($worked), .issue])) as $mix
    | ($restItems | sort_by([class_rank($worked), .issue])) as $rest
    | (if $every > 0 then
         (reduce range(0; ($rest | length)) as $i ({out: [], used: 0};
            .out += [$rest[$i]]
            | if (((($i + 1) % $every) == 0) and (.used < ($mix | length)))
              then .out += [$mix[.used]] | .used += 1
              else . end)
          | .out + ($mix[.used:]))
       else
         (($rest + $mix) | sort_by([class_rank($worked), .issue]))
       end) as $tail
    | ($lead + $tail);
  . as $all
  | ($all | map(select(.verdict == $queued))) as $queue
  | ($queue | group_by(band_rank($bandOrder)) | map(ladder(.)) | add // []) as $ranked
  # The per-item override a person writes lifts its item ahead of every other (capability `loop-queue-pin`): the
  # pinned items lead, in the class and issue order every other stream keeps, and the rest keep their own relative
  # order. A pin lifts; it excludes nothing and changes no verdict, label or count.
  # A rework leads everything but the pin (#1584, the owner rule of 2026-12-21): a request whose branch already carries
  # the work is tried for its landing before anything new is started, because every fresh item over a live file set
  # becomes one more branch the forge cannot take — the queue has to drain, not refill.
  # Finishing begun work outranks starting new work (issue #1541): an item whose kept branch carries commits the base
  # does not comes after the pins and ahead of the rank, because a start from nothing pays again for what the branch
  # already holds. The pin still wins, and begun excludes nothing either.
  | (($ranked | map(select(.pinned)) | sort_by([class_rank($worked), .issue]))
     + ($ranked | map(select(.pinned | not) | select((.rework // "") != "")) | sort_by(.issue))
     + ($ranked | map(select(.pinned | not) | select((.rework // "") == "") | select(.begun == true)) | sort_by([class_rank($worked), .issue]))
     + ($ranked | map(select(.pinned | not) | select((.rework // "") == "") | select(.begun != true)))) as $order
  | reduce range(0; ($order | length)) as $i ($all;
      . as $records | ($order[$i].issue) as $id
      | map(if .issue == $id then .rank = ($i + 1) else . end))
' --arg queued "$queued_verdict") || loop_die "prescreen: could not rank the candidates"
# The queue is consumed in the order it is written — `state.sh next` reads its head, and the run starts what it finds
# there — so the records leave this script in **rank** order rather than in the order the tracker listed them. Measured
# 2026-11-07: without this sort the run worked #823 (rank 29) while a next-up item stood at rank 1, because the tracker
# answers newest-first and the rank was a field beside the order rather than the order itself.
records=$(printf '%s' "$ranked" | jq -c 'sort_by(if .rank == null then 1e9 else .rank end)')

eligible_count=$(printf '%s' "$records" | jq --arg queued "$queued_verdict" '[.[] | select(.verdict == $queued)] | length')
excluded_count=$(printf '%s' "$records" | jq --arg queued "$queued_verdict" '[.[] | select(.verdict != $queued)] | length')

# The queue, the exclusions and the per-item gate fields are one write, because they are one answer.
printf '%s' "$records" | loop_state queue --boundary-id "$prescreen_id" --read-at "$prescreen_read_at" >/dev/null

# The refusal labels, applied after the queue: a tracker write that fails is reported and does not stop a
# run, because the verdict, its reason and its evidence are already in the run's own state and report.
while IFS=$'\t' read -r write_issue write_label; do
  [ -n "$write_issue" ] && [ -n "$write_label" ] || continue
  loop_labels "$write_label" "$write_issue" >&2 ||
    printf 'pre-screen: could not write %s on #%s — the refusal is in the report and the run continues\n' \
      "$write_label" "$write_issue" >&2
done < "$label_writes"

# The tier-B refusal's line, written on the item after the queue for the same reason and with the same repair: a
# tracker write that fails is reported and does not stop a run, because the verdict and its reason are already in
# the run's state and report.
while IFS=$'\t' read -r write_issue write_body; do
  [ -n "$write_issue" ] && [ -n "$write_body" ] || continue
  refusal_text=$(printf '%s' "$write_body" | jq -r '.')
  if gh issue comment "$write_issue" --body "$refusal_text" >/dev/null 2>&1; then
    printf 'pre-screen: the readiness refusal was written on #%s\n' "$write_issue" >&2
  else
    printf 'pre-screen: could not write the readiness refusal on #%s — the verdict is in the report and the run continues\n' \
      "$write_issue" >&2
  fi
done < "$comment_writes"

if [ "$json" -eq 1 ]; then
  printf '%s\n' "$records"
else
  printf 'pre-screen: %s eligible, %s excluded — gates 2-5 stay the worker'"'"'s (design D6)\n' "$eligible_count" "$excluded_count"
  printf '%s' "$records" | jq -r --arg queued "$queued_verdict" '.[] |
    if .verdict == $queued
    then "  #\(.issue) [\(.class)/\(.category)] rank \(.rank)\(if .pinned then " pinned" else "" end) — \(.title | .[0:80])\(if (.absentCitation // "") != "" then " (cites absent `\(.absentCitation)`)" else "" end)"
    else "  excluded #\(.issue) \(.verdict): \(.reason)" end'
fi
# An empty queue has two causes and they are not the same answer (#231): the tracker refused every candidate, or it
# did not answer at all. Only the first is a stop; the second is an outage, and the run must not print "nothing
# eligible" over it.
if [ "$eligible_count" -eq 0 ] && [ "$unreadable_count" -gt 0 ]; then
  loop_die "prescreen: $unreadable_count of $count candidate(s) could not be read — nothing is queued and nothing was refused, so the tracker's answer is unknown"
fi
[ "$eligible_count" -gt 0 ] || exit "$LOOP_STOP"
exit "$LOOP_OK"
