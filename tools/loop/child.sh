#!/usr/bin/env bash
# child.sh — the child's supervision: the four bounds a child is held to, the role and the command it is
# started with, `run_child` itself, the tail that follows the gate, and the stop arms a child's own end runs.
# Fourth in the engine's order (`layout.tsv`), after `lib.sh`, `evidence.sh` and `leftovers.sh`; the entry that
# sources it follows, so `run_child` may read the evidence and adopt the leftovers and the entry may call it.
#
# Sourced by `run.sh` only, and once: the guard below is what makes a second read side-effect free.
[ -n "${LOOP_CHILD_SH:-}" ] && return 0
LOOP_CHILD_SH=1

# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/evidence.sh
source "$here/evidence.sh"
# shellcheck source=tools/loop/leftovers.sh
source "$here/leftovers.sh"

# The child is a wrapper (`pi-child-events.sh`) with the agent under it, and the agent is what holds the turn. A kill
# that reaches only the wrapper leaves `pi` alive: measured 2026-12-23, a worker ran 50 minutes past its 45-minute cap
# and kept writing into the kept worktree because `kill -TERM -"$child"` matched no process group — the wrapper is not
# a group leader, and the fallback killed the wrapper alone. The tree is walked from the wrapper down instead.
kill_child_tree() { # <pid> — the process and everything it started, deepest first
  local pid="$1" kid kids
  kids=$(pgrep -P "$pid" 2>/dev/null || true)
  for kid in $kids; do kill_child_tree "$kid"; done
  kill -TERM "$pid" 2>/dev/null || true
}
# What one child may run (issue #1826). Two recorded numbers measure different things, and neither may silently win:
# `LOOP_CHILD_MAX_SECONDS` (45 min) bounds **one phase**, so a stall costs a fraction of an item, and
# `LOOP_ITEM_GATE_SECONDS` bounds **an item's whole gate**. The cap used to answer the larger of the two, so the
# item's gate raised the ceiling of every child: with 2 700 s and 7 200 s recorded, every child ran 2 h 40 min, the
# 45-minute bound never fired, and a worker that polled its own gate in ten-minute sleeps was cut at the item
# ceiling — measured 2026-12-29 on #1790 (epic #1789), with #1551 and #1795 the same way: 438 cuts against 68
# closures, and no landing. The cap is therefore the **phase's own**: the floor below, and only a role that
# genuinely needs longer may raise it, through its own key (`LOOP_CHILD_MAX_SECONDS_<ROLE>`) — the per-role
# indirection the turn bound and the context bound already read (`child_turn_bound`, `child_context_bound`). The
# gate phase keeps what an item's gate owes through that key of its own, because a gate child ended inside its own
# item's cost is a green change the run pays for and then discards: measured 2026-10-26, one gate round of a
# `tools/loop/**` item cost 971 s over 23 suites, an item owed 957 s + 233 s + 972 s of gate and 542 s of phases —
# 2 704 s against the 2 700 s constant — and the child was ended 8 s after its green `gate-summary.xml` was written
# (#310, and #664, #666 the same way).
child_cap() { # child_cap <role> → the seconds that role's child may run
  local role="${1:-}" floor own
  floor="${LOOP_CHILD_MAX_SECONDS:-2700}"
  case "$floor" in ''|*[!0-9]*|0) floor=2700 ;; esac
  [ -n "$role" ] || { printf '%s\n' "$floor"; return 0; }
  # The role's own key, read through the core like the turn bound and the context bound (issue #1132): the key, the
  # value and whether the recorded key fired are one answer, so two readers cannot drift apart. The key the profile
  # records for this role is the only thing that may raise the floor above it.
  own=$(loop_core bounds --profile "${LOOP_CONF_PATH:-$LOOP_CONF}" --role "$role" \
    --prefix LOOP_CHILD_MAX_SECONDS --fallback "$floor" --value)
  case "$own" in ''|*[!0-9]*|0) own="$floor" ;; esac
  printf '%s\n' "$own"
}

# The key the cap above was read from: the role's own key when the profile records one for it, and the floor's key
# when it does not — so the transcript names the bound that fired and the archive attributes the cut to it (the rule
# issue #1308 gave the clock, applied to the key the clock was read from).
child_cap_key() { # child_cap_key <role> → the key that role's cap was read from
  local role="${1:-}" answer key
  [ -n "$role" ] || { printf 'LOOP_CHILD_MAX_SECONDS\n'; return 0; }
  answer=$(loop_core bounds --profile "${LOOP_CONF_PATH:-$LOOP_CONF}" --role "$role" \
    --prefix LOOP_CHILD_MAX_SECONDS --fallback "${LOOP_CHILD_MAX_SECONDS:-2700}") || answer=""
  key=$(printf '%s' "$answer" | jq -r 'select(.fired == true) | .key // empty' 2>/dev/null)
  [ -n "$key" ] || key="LOOP_CHILD_MAX_SECONDS"
  printf '%s\n' "$key"
}

# The stall clock, read from what the child produces and not from its traffic alone (issue #1844). A worker's poll is
# `sleep 600; tail …`: one call every ten minutes, each writing the stream inside the recorded window, so a clock that
# reads only the stream's mtime never reaches its bound however long the poll runs — measured 2026-12-30 on #1790, whose
# event stream ends on that call repeated, cut at the wall-clock cap instead. The worktree is the other clock: a phase
# that writes the tree leaves a changed file or a commit behind, and a child that leaves neither for the whole bound is
# waiting, not working. Both clocks are read here, so the case that names the invariant reads the reader the guard
# reads and not a copy of it.
child_stall_idle() { # child_stall_idle <now> <stream mtime> <last progress> → the seconds the child has produced nothing
  local now="$1" mtime="$2" progress_at="$3" idle still
  idle=$(( now - mtime ))
  [ "$idle" -ge 0 ] || idle=0
  if [ -n "$progress_at" ]; then
    still=$(( now - progress_at ))
    [ "$still" -gt "$idle" ] && idle="$still"
  fi
  printf '%s' "$idle"
}

# How many turns a child may take before the run ends it, **per role** (issues #686, #784). The wall clock bounds
# how long a child runs and says nothing about how much it spends being slow to converge: `cacheRead` is 97 % of
# the archive's spend, a turn re-reads the whole conversation, and no turn amortises two calls, so a heavy item is
# a chain of single-call turns at 85–106 k context each. The bound used to be the **item's**, one count over the
# event stream every child of the item appends to, so the worker, the round before the gate, the gate, the tail and
# each review round spent from one pot and the last phase inherited the remainder: measured 2026-11-05 over the ten
# items that ran all the phases, #780 spent 80/34/42/41 turns on its first four children and ended its round-1
# reviewer at 53 of the same 250, and #767 gave its round-2 worker three. The bound is the **child role's own** now,
# read through `child_role`, so a phase is bounded by what that phase costs and not by what the phases before it
# spent. The item's total is still counted and reported — `metrics.turns`, the report's `calls:` line, the band
# `LOOP_ITEM_TOKENS_WARN` records — and it stops nothing. The count is read from the stream the child appends to
# (`child_turns`), never from a child's claim. `0` is no bound, and a role this project records no key for has none:
# a project with no such record owes nothing by it, the shape `LOOP_MIN_FREE_MIB` and `LOOP_ITEM_TOKENS_WARN`
# already have. The derivation of this project's six values is beside them in `loop.conf`.
child_turn_bound() { # child_turn_bound <role> → the turns that role may spend; 0 = no bound
  # One answer from the core (issue #1132): the key, the value and whether the recorded key fired are resolved in
  # `tools/loop/core/Bounds.java`, so the two readers cannot drift and a role whose key stopped matching the profile is
  # a number a case can see rather than a silent fallback. The profile is read by the core, the fork and the kill stay here.
  loop_core bounds --profile "${LOOP_CONF_PATH:-$LOOP_CONF}" --role "$1" --prefix LOOP_CHILD_TURNS_MAX --fallback 0 --value
}

# The checks a child may spend, read like every other bound instead of inline in the run's prelude (issue #1134): the
# key is one global and it carries no role, so the role is the empty one and the core's plain-default arm answers it
# without a role of its own. `0` and an absent key are both no bound, the rule the profile follows everywhere (D16).
child_checks_bound() {
  loop_core bounds --profile "${LOOP_CONF_PATH:-$LOOP_CONF}" --role "" --prefix LOOP_CHILD_CHECKS_MAX --fallback 0 --value
}

# What the item's key above cannot say: the phases it bounds are not one population. Measured on 2026-11-10 over the
# day's three runs (`.pi/issue-loop/runs/2026-11-09T21:42:41Z.json`, `runs/2026-11-10T08:19:24Z.json`, `run.json`):
# 19 items attempted, 9 recorded `cut`, and 8 of the 9 ended at a largest context of 199 178–211 475 against the
# recorded 200 000 — 0.4 % under it to 5.7 % over. Each of those belonged to the role whose work **is** reading the
# item: four to the rework worker that answers a findings list, three to the review round that reads the diff, one to
# the tail. The items that closed the same day read 114 522, 116 750, 155 145, 174 700, 191 637 and 192 886 — the
# largest 3.6 % **under** the stop — so the item's one number sat inside the population that finishes, and whether a
# session was converging or running away was decided by which side of 200 000 it happened to be on.
#
# A role's own key is therefore read the way its turns are (`LOOP_CHILD_TURNS_MAX_<ROLE>`, issue #784): what a reading
# phase may spend is a fact about that phase. A role whose key is absent inherits the item's, so a project that
# records nothing new is bounded exactly as before, and a role recorded `0` is unbounded by it, as the item's `0` is.
child_context_bound_key() { # child_context_bound_key <role> → the key that role's context stop is read from
  # …read through the core for the same reason `child_turn_bound` is (issue #1132): one answer, and the key the answer
  # names is the key the value came from.
  loop_core bounds --profile "${LOOP_CONF_PATH:-$LOOP_CONF}" --role "$1" --prefix LOOP_ITEM_CONTEXT_MAX --key
}

child_context_bound() { # child_context_bound <role> → the tokens that role's child may reach; 0 = no bound
  loop_core bounds --profile "${LOOP_CONF_PATH:-$LOOP_CONF}" --role "$1" --prefix LOOP_ITEM_CONTEXT_MAX \
    --fallback "$item_context_max" --value
}

# Which bound ended a child, read back from the transcript the run wrote it into. Three of them end an item's worker
# and two of them are a phase a fresh session is the cheaper half of (issues #851, #856): the context bound and the
# checkpoint above it are what a *new* session pays instead of the re-read of a grown one, while the turn bound and
# the wall clock measure what the child spent failing to converge. `run_child` already names the bound it enforced and
# the key it is recorded in, so this is one read of one line and not a second reading of the stream.
child_ended_by_context_bound() { # <report> → 0 when that child's own LOOP-TIMEOUT line names a context split
  case "$(report_field "$1" LOOP-TIMEOUT 2>/dev/null)" in
    *"the recorded context bound of"*|*"the recorded context checkpoint of"*) return 0 ;;
  esac
  return 1
}

# The host is part of a run's numbers, so the run reads it and names it beside the budget. Both values are
# recorded (`loop.conf`, `LOOP_MIN_FREE_MIB` and `LOOP_MEMINFO_PATH`) because both are facts about the host and
# neither is a fact about a phase (D16). Measured 2026-10-19 (issue #209): item #126's gate found 194 MB free
# and 18 GB of shared swap and spent 30 min inside `:app:kspMobileDebugUnitTestKotlin` that takes 3m47s on a
# quiet host, and a `free` taken during another run of the same tree read 467 MB free against 13.9 GB of swap
# used. The run's wall time then measures the desktop session, not the change. A host that publishes no
# `MemAvailable` — a container without procfs, a platform that keeps the number elsewhere — makes the check
# pass: a check that cannot be made is not a refusal, and the engine must run there too.
host_free_mib() { # → MiB the host has available, or nothing when this host publishes no such number
  local meminfo kb
  meminfo="${LOOP_MEMINFO_PATH:-/proc/meminfo}"
  [ -n "$meminfo" ] || return 0
  [ -r "$meminfo" ] || return 0
  kb=$(sed -n 's/^MemAvailable:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$meminfo" 2>/dev/null | head -1)
  case "$kb" in ''|*[!0-9]*) return 0 ;; esac
  printf '%s\n' $((kb / 1024))
}

# A repository whose `core.bare` is true is not a work tree: `git status` still answers, so a run looks healthy,
# but every merge, fast-forward and commit in it is refused with "this operation must be run in a work tree".
# The run merges the branch it closes (#229) and so does the caller's publish, and both then read as "the branch
# could not be merged" — the real cause never named (issue #241, measured 2026-10-21: five refused
# fast-forwards, `git config --get core.bare` → `true`, `git rev-parse --is-inside-work-tree` → `false`, and one
# `git config core.bare false` fixed all of it). The run refuses before it writes anything, and says what to do.
# The command a child is started on, resolved from the two dimensions the run knows before it forks that child (issue
# #821): the role its prompt's name gives it (`child_role`, defined below beside `run_child`) and the class the item's
# own label carries (`class/<value>`, read before the item's first child starts). The chain is most specific first:
#
#   LOOP_AGENT_CMD_<ROLE>_<CLASS>   the role, refined by the item's class
#   LOOP_AGENT_CMD_<ROLE>           the role
#   LOOP_AGENT_CMD_<HEAD>_<CLASS>   the role it belongs to, refined by the class
#   LOOP_AGENT_CMD_<HEAD>           the role it belongs to — where `reviewer-pre-gate` inherits `REVIEWER`
#   LOOP_AGENT_CMD                  the project's one command
#
# `<HEAD>` is the role up to its first hyphen, so a qualifier inherits the command of the role it qualifies by one rule
# and not by a case per family. The class is a refinement of the role it is spelled after, which is why a role that
# records a command of its own still beats its head's class key. The chain itself is built where a case can walk it —
# the `agent-command` verb of `tools/loop/core/AgentCommand.java` answers the candidates in their order and the key that
# fired (issue #1133) — and this reader keeps the name and the call site it already had.
child_agent_cmd_key() { # child_agent_cmd_key <role> <class> → the key recording that child's command
  # One answer from the core (issue #1133): the four candidates, their order, and the project's single command when none
  # of them records a value, are resolved in `tools/loop/core/AgentCommand.java`. What the chain used to be — four keys
  # built with `tr` and `sed` and read by `loop_conf_value` here — no case could see without starting a whole run, and
  # no project records a class-refined command, so the class arm had no recorded value anywhere.
  loop_core agent-command --profile "${LOOP_CONF_PATH:-$LOOP_CONF}" --role "$1" --class "${2:-}" \
    --prefix LOOP_AGENT_CMD --key
}

# How many turns the child running now has taken, read from the stream the adapter keeps for it (issue #686):
# `tools/pi-child-events.sh` appends one JSON object per event to the file `LOOP_CHILD_EVENTS` names, and a turn
# ends in exactly one `turn_end` line — the unit `tools/loop/state.sh` sums a child's spend per and the archive's
# 1.05–1.16 tool calls per turn are amortised over. A stream that is absent, empty or unreadable is no count
# rather than an error: a child whose command writes no events is bounded by its clock alone, as it was before,
# and a count this wait cannot take never ends a child.
child_turns() { # child_turns <events file> → the `turn_end` lines it holds, plus the turns a rotation dropped
  local n r
  [ -n "${1:-}" ] && [ -f "$1" ] || { printf '0\n'; return 0; }
  n=$(grep -cE '"type": *"turn_end"' "$1" 2>/dev/null) || true
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  # A rotated stream no longer holds the turns it dropped, and the count a bound compares against must not fall when
  # the writer rotates (issue #802): the record the adapter writes first carries them, cumulative, so a reader adds
  # what the stream says it dropped to what it still holds.
  r=$(sed -n 's/.*"type": *"stream_rotation".*"dropped_turn_ends": *\([0-9][0-9]*\).*/\1/p' "$1" 2>/dev/null |
    awk '{ sum += $1 } END { printf "%d", sum + 0 }')
  case "$r" in ''|*[!0-9]*) r=0 ;; esac
  printf '%s\n' "$(( n + r ))"
}

# The size of the conversation the child is paying for (issue #760), read from the same stream as the turn count and
# in the same whole second. A turn is not a unit of cost — every turn re-reads the whole context — so the reading
# that says what a further turn will cost is the largest one the stream has reported: `input + cacheRead` of a usage
# record (cumulative within a response, so the peak is what the window had to hold) or a `compaction_end`'s
# `tokensBefore` (the size it had to hold before it shrank), whichever is greater. It is the number
# `state.sh`'s `child_usage_json` takes for the report, taken while the child still runs.
#
# Only the complete lines appended since the last look are read: `wc -l` is the boundary, and a line still being
# written carries no newline, so a partial record is never parsed. That is what keeps a once-a-second reading cheap
# on a stream that runs to megabytes, where a re-parse of the whole file would spend on `jq` what the bound saves on
# tokens. A stream that is absent, empty or unreadable is no reading rather than an error, exactly as `child_turns`
# treats one: a child whose command writes no events stays bounded by its clock and by its turns.
child_context() { # child_context <events file> <lines already read> → "<largest context in the new lines> <lines read>"
  local f="${1:-}" done_lines="${2:-0}" total blob max
  [ -n "$f" ] && [ -f "$f" ] || { printf '0 0\n'; return 0; }
  total=$(wc -l < "$f" 2>/dev/null) || true
  case "$total" in ''|*[!0-9]*) total=0 ;; esac
  case "$done_lines" in ''|*[!0-9]*) done_lines=0 ;; esac
  # A count below the seed is a stream that was **rewritten** under this child — the adapter rotates it when it passes
  # its byte bound — and not a child whose lines begin at 0: reading from the head would hand this child every earlier
  # child's reading as its own, which is what ended item #1004's gate child 28 s in at another session's 201 443
  # (issue #1010). Nothing is read here; the caller re-anchors the seed at this child's own `session` event.
  if [ "$total" -lt "$done_lines" ]; then printf '0 %s\n' "$total"; return 0; fi
  max=0
  if [ "$total" -gt "$done_lines" ]; then
    blob=$(tail -n +$((done_lines + 1)) "$f" 2>/dev/null | head -n $((total - done_lines)) | jq -s -c '
      (([.[] | select(.type == "message_update" or .type == "turn_end") | (.usage? // .message.usage?) | select(type == "object")
          | ((.input // 0) + (.cacheRead // 0))] | max) // 0) as $turn
      | (([.[] | select(.type == "compaction_end") | (.result?.tokensBefore? // empty) | numbers] | max) // 0) as $compacted
      | [$turn, $compacted] | max' 2>/dev/null) || blob=""
    case "$blob" in ''|*[!0-9]*) blob=0 ;; esac
    max=$blob
  fi
  printf '%s %s\n' "$max" "$total"
}

# Where this child's own session stands in the item's stream (issue #1010). Every child of an item appends to one
# stream, and the adapter rotates it — dropping the oldest lines — so the line count a child was seeded with can stop
# naming a line of the file while it runs. The last `session` event is then the boundary between the earlier children
# and this one: what stands after it is this child's own, and what stands before it is another child's reading. `0`
# is no session in the file, which is a rotation that took this child's own event with it rather than a file whose head
# is this child's: the caller refuses to read instead of starting at line 1.
child_session_line() { # child_session_line <events file> → the line the last `session` event stands on (0: none)
  local f="${1:-}" line
  [ -n "$f" ] && [ -f "$f" ] || { printf '0\n'; return 0; }
  line=$(grep -nE '^\{"type": *"session"' "$f" 2>/dev/null | tail -1 | cut -d: -f1)
  case "$line" in ''|*[!0-9]*) line=0 ;; esac
  printf '%s\n' "$line"
}

# Why a child that answered nothing may have answered nothing (issue #828): a provider that refuses every request
# leaves the proof inside the child's own event stream — a `turn_end` on `stopReason: error` carrying the provider
# and the model, and an `auto_retry_end` carrying the `finalError` — and the arm that records the run's "could not
# start" stop read none of it, so a reader of the stop reason could not tell a refused provider from a broken child
# (measured 2026-11-01: `.pi/issue-loop/items/85/events.jsonl` ends on a 429 weekly-limit refusal beside a 0-byte
# `worker-report.md`, and the run's stop named no part of it). Read from the tail of the stream, because the
# refusal is the newest thing in it and the file runs to megabytes; a stream that is absent, unreadable or carries
# no refusal is no reading rather than an error, exactly as `child_turns` treats one. The refusal's own text is
# squeezed to one line so the reason stays one line.
child_refusal() { # child_refusal <events file> → "<provider>/<model>: <refusal>" for the last refused request, or empty
  local f="${1:-}" out
  [ -n "$f" ] && [ -f "$f" ] || return 0
  out=$(tail -n 200 "$f" 2>/dev/null | jq -rs '
    [ .[] ] as $e
    | ($e | map(select((.finalError? // "") != ""
                        or (.message?.errorMessage? // "") != ""
                        or (.message?.stopReason? // "") == "error")) | last) as $refused
    | select($refused != null)
    | ($e | map(select((.message?.provider? // "") != "")) | last) as $named
    | (($named.message.provider // "")
       + (if ($named.message.model // "") != "" then "/" + $named.message.model else "" end)) as $who
    | (($refused.finalError // $refused.message.errorMessage // "")
       | gsub("[\\r\\n\\t]+"; " ")) as $why
    | select($why != "")
    | (if $who == "" then "" else $who + ": " end) + $why' 2>/dev/null) || out=""
  printf '%s' "$out"
}

# Which role a child plays, derived from the prompt's name — the same ones the fixture stub distinguishes
# (`worker`, `worker-rework`, `worker-gate`, `worker-tail`, `reviewer`, `reviewer-pre-gate`) and the naming `phase`
# already carries. The role names two configuration keys — `LOOP_AGENT_CMD_<ROLE>` and `LOOP_CHILD_TURNS_MAX_<ROLE>` —
# so a prompt file renamed for a round or a retry cannot move a child to another command or under another bound:
# `reviewer-prompt-2-retry.md` and `reviewer-prompt-1.md` are both `reviewer`. The order of the arms is the rule: a
# tail and the round before the gate are named before the plain worker and reviewer shapes they also match, and the
# rework round before the worker it is rendered from (issue #784).
#
# The rework round is a role and not a round (issue #821): the child a refusal buys answers a findings list and plans
# nothing, so it is priced and bounded apart from the item's first worker pass. What makes it a role is that the run
# renders its prompt at a site of its own — `worker-prompt-round2.md` — and the prompt's name is the only input
# `child_role` reads, so the arm reads the artifact the run already writes.
child_role() { # child_role <prompt-file> → worker | worker-rework | worker-gate | worker-tail | reviewer | reviewer-pre-gate
  case "${1##*/}" in
    *-tail*) printf 'worker-tail' ;;
    *pre-gate*) printf 'reviewer-pre-gate' ;;
    *gate*) printf 'worker-gate' ;;
    *round2*) printf 'worker-rework' ;;
    reviewer-*) printf 'reviewer' ;;
    worker-*) printf 'worker' ;;
    *) printf '%s' "$(basename "$1" .md)" ;;
  esac
}

# The progress reader lives in `lib.sh` (it is pure, and a case must be able to read it); the wait bound is read at the
# call site below, beside the other per-role bounds.
run_child() { # run_child <prompt-file> <report-file> — every child goes through LOOP_AGENT_CMD (D3)
  # The child is bounded by the recorded wall-clock (`LOOP_CHILD_MAX_SECONDS`, default 2700 = 45 min) and not
  # only by the run's `--minutes`: the deadline is consulted between items, so a child that never returns
  # spends the whole budget inside one wait and nothing notices (measured 2026-10-19: an item's worker phase
  # ran 83 min that way — issue #203). A child that outlasts the cap is ended together with everything it
  # started and its transcript says so, so the run's ordinary "exited N" path records the item `blocked`.
  # A third bound lives beside it, the child's own turns (`LOOP_CHILD_TURNS_MAX_<ROLE>`, issues #686 and #784), and
  # it ends the child the same way: the wall clock says how long a child may run, not how much it spends failing to
  # converge, and each role is bounded by what that role costs rather than by what the item has already spent.
  # The working directory is the project and not the worktree on purpose: the project's own tool policy is
  # resolved at the directory the process starts in, and every path the child is handed — the work package,
  # its evidence directory, the change root its prompt names — lies inside the project. The tree it is told
  # to change is still the worktree, by the path in its prompt.
  local before after rc phase child_cmd role role_key role_cmd turns_max turns_base stop hb started interval poll cap cap_key child timed_out=0 sweep status_file ended_by deadline_epoch now last_second hb_base next elapsed turns ctx_lines=0 ctx_max=0 ctx_warned=0 ctx_has_work=0 ctx_read ctx_new ctx_prev ctx_anchor ctx_bound ctx_bound_key checks_max checks_seen=0 checks_done=0 chk_new chk_read chk_done
  # The patch the child this call ends left its work in, and nothing from the child before it: `keep_leftovers`
  # sets it, and the item's record must name the patch of the child that just ended (issue #674).
  leftover_patch=""
  before=$(project_state)
  phase=$(basename "$1" .md)
  # Which command starts this child — the same one indirection, one step finer, and now read from two dimensions rather
  # than one (issue #821): the role, its head, and the item's class, in that order of specificity
  # (`child_agent_cmd_key`, above). A role whose key the project recorded runs its children through it
  # (`LOOP_AGENT_CMD_REVIEWER`, say); a role that records none inherits the key of the role its name qualifies, and only
  # a role whose head records nothing keeps the single `LOOP_AGENT_CMD`, so a project that configures nothing runs one
  # command everywhere (the keys are empty in this project's `loop.conf`). What it buys is the difference the transcript
  # already measures: over 227 items (2026-11-03, `tools/loop-spend.py --json`) the reviewer's 7 522 turns carry 53.6 k
  # tokens each against the worker's 84.5 k at 25 654 turns, and the reviewer's job is a diff against the item's own
  # checklist. Which model a role runs on is a value this project records, not a fact the engine knows: no script under
  # `tools/loop/` names a model.
  child_cmd="$LOOP_AGENT_CMD"
  role=$(child_role "$1")
  role_key=$(child_agent_cmd_key "$role" "${class:-}")
  role_cmd=$(loop_conf_value "$role_key")
  if [ -n "$(printf '%s' "$role_cmd" | tr -d '[:space:]')" ]; then child_cmd="$role_cmd"; fi
  # …and the turns this role may spend, read from its own key rather than from one count the whole item shares (#784).
  turns_max=$(child_turn_bound "$role")
  # …and the checks of the gate's own work this child may start by hand (issue #882). One bound for every role: what
  # a child iterates on is the case its own diagnosis named, and that count is the same work in every phase.
  checks_max=$(child_checks_bound)
  # …and the context this role's child may reach, read from its own key where the profile records one and from the
  # item's where it does not. The key is kept beside the value because the transcript a person reads must name the
  # bound that fired, exactly as the turn bound's line names its own key.
  ctx_bound=$(child_context_bound "$role")
  ctx_bound_key="LOOP_ITEM_CONTEXT_MAX"
  if [ "$ctx_bound" != "$item_context_max" ]; then ctx_bound_key=$(child_context_bound_key "$role"); fi
  # The stream every child of the item appends to already holds what the children before this one spent, so the bound
  # is read as a **difference**: the count standing here is the baseline and what this child is bounded by is the
  # turns it adds. Read before the child starts, so a turn it takes between the fork and this line is its own.
  turns_base=$(child_turns "${LOOP_CHILD_EVENTS:-}")
  # …and the context bound is a difference for the same reason and one more (issue #851). A reading taken from the whole
  # stream is the **item's** largest context, not this child's — so a child started on a fresh window inherited the
  # number that ended the child before it, and a continuation (whose whole point is the fresh window) was ended on its
  # first reading by the bound that cut its predecessor. The lines standing here are this child's baseline, and what it
  # is bounded by is the reading it adds.
  ctx_lines=0
  if [ -f "${LOOP_CHILD_EVENTS:-}" ]; then ctx_lines=$(wc -l < "$LOOP_CHILD_EVENTS" 2>/dev/null || printf 0); fi
  case "$ctx_lines" in ''|*[!0-9]*) ctx_lines=0 ;; esac
  # …and the checks it runs by hand are a difference for the same reason (issue #882): the stream carries the checks
  # the children before this one ran, and what this child is bounded by is the count it adds. `checks_seen` holds it,
  # `checks_done` the lines already read.
  checks_seen=0
  checks_done=0
  if [ -f "${LOOP_CHILD_EVENTS:-}" ]; then checks_done=$(wc -l < "$LOOP_CHILD_EVENTS" 2>/dev/null || printf 0); fi
  case "$checks_done" in ''|*[!0-9]*) checks_done=0 ;; esac
  # The worker is the child whose gate result the run reads out of the worktree, so it starts on a tree that
  # carries no other child's test results (issue #253). The **tail** child is the exception and is why this line is
  # not a `worker*` glob (issue #744): it is started *after* the gate wrote those results because the archive it
  # writes is read from them, so clearing them there would leave the item blocked on a gate result the run itself
  # had deleted. The **gate** child is the other exception (issue #758): the change child that went before it already
  # started on a cleared tree, and what stands in the tree now is that child's own focused runs, which the gate it is
  # about to run supersedes.
  case "$phase" in
    worker-tail*) ;;
    worker-gate*) ;;
    worker*) clear_stale_test_results ;;
  esac
  interval="${LOOP_PROGRESS_SECONDS:-30}"
  case "$interval" in ''|*[!0-9]*|0) interval=30 ;; esac
  # How often the wait *looks*, which is not how often it reports (issue #259): a whole second of granularity charged
  # every child 1–2 s of sleep — the poll, and the join of the heartbeat beside it — and one run case drives up to
  # three children. Validated like the two bounds: a value that is no positive number falls back to the default rather
  # than stopping the wait, and a bare `0` is not a busy loop.
  poll="${LOOP_POLL_SECONDS:-0.05}"
  case "$poll" in ''|.|*.|*[!0-9.]*|*.*.*) poll=0.05 ;; esac
  case "$poll" in *[1-9]*) ;; *) poll=0.05 ;; esac
  # The bound this child is given, derived once by `child_cap` from the profile's recorded numbers (issue #1826): the
  # phase's own floor, raised only by the role's own key, and the key the answer was read from — so the transcript
  # that ends the child and the run's own line name one number and one key.
  cap=$(child_cap "$role")
  cap_key=$(child_cap_key "$role")
  stop="$2.progress-stop"
  rm -f "$stop"
  : > "$2"
  rm -f "$2.outside-write"
  # The record the wait ends on is cleared **before** the child can write it (issue #227): cleared after the
  # launch, a child that finished inside the gap between the fork and the `rm` had its own completion record
  # deleted, and the run then waited the whole cap for a child that had already finished.
  status_file="$2.status"
  rm -f "$status_file"
  started=$(date +%s)
  loop_emit child-started phase="$phase" log="$2"
  # `set -m` on the one command that starts the child, immediately undone: a background job of a shell with job
  # control is its own process group, which lets the cap end the child *and its descendants*; its stdin is closed
  # (a background member that reads a terminal is stopped, not run). The report is opened **append** after the
  # `: > "$2"` above: with `>` the child's fd 1 and 2 share offset 0 while its own `>>` words sit at end-of-file, so
  # a later stderr write — a shell's `Terminated\n` for the child the cap ended — overwrote its first line's head.
  set -m
  ( cd "$LOOP_ROOT" && $child_cmd "$1"; printf '%s\n' "$?" > "$2.status" ) >> "$2" 2>&1 < /dev/null &
  child=$!
  active_child="$child"
  set +m
  ( hb_pid=$BASHPID
    stall_named=0
    hb_base=$SECONDS
    # The reading's own cadence, in whole seconds of this shell's clock (issue #673): the first reading is taken on
    # the first look, and the block below advances the next one to a whole second after each reading.
    read_next=$SECONDS
    next=$interval
    while [ ! -e "$stop" ]; do
      sleep "$poll"
      [ -e "$stop" ] && break
      # The difference is read *while the child runs*, because a writer is gone by the time the transcript is
      # written: only here can the run say which processes were alive at the moment the tree changed, and which of
      # them belong to this child's own tree. It is read **once per whole second of the child's life**, and not on the
      # reporting cadence (issue #673): an interval a person configures to read progress is not a resolution for
      # evidence, and a reading that arrives after a transient writer has gone places nothing — the case that pins a
      # placed write had to lower `LOOP_PROGRESS_SECONDS` to 1 s to be answered at all, which left it 1 s of phase
      # margin against the writer's own life and made it flaky. One reading per child once a difference is found — the
      # first difference is the one a reader of the item needs, and a tree another process keeps rewriting would
      # otherwise fill the item's directory.
      if [ ! -e "$2.outside-write" ] && [ "$SECONDS" -ge "$read_next" ]; then
        read_next=$(( SECONDS + 1 ))
        now=$(project_state)
        if [ "$now" != "$before" ]; then
          outside_write_seen "$before" "$now" "$child" "$hb_pid" > "$2.outside-write" 2>/dev/null || true
        fi
      fi
      # The heartbeat reports elapsed **seconds**, never the number of looks (issue #259): the wait looks twenty times
      # a second, so a count of iterations would shrink the interval along with the granularity and a configured 30
      # would have become 1.5 s of wall clock.
      elapsed=$(( SECONDS - hb_base ))
      [ "$elapsed" -ge "$next" ] || continue
      next=$(( elapsed + interval ))
      # …and how long the child's own stream has been silent (issue #1325): pi emits nothing while a tool runs, so a
      # child waiting on a fifty-seven-minute mutation sweep and a child thinking hard produced the same heartbeat —
      # measured 2026-12-12 on #1317, where every line for an hour read `running 61m30s — log 0 B, worktree 13 changed
      # file(s), 0 commit(s)`. The stream is the child's own log, whose size is the fact already read here: a size that
      # has not moved since the last look is a child that has written nothing since then, which is what a tool call looks
      # like from outside. The run's own events file cannot answer this — the heartbeat itself writes to it.
      log_now=$(wc -c < "$2" 2>/dev/null || printf 0)
      case "$log_now" in ''|*[!0-9]*) log_now=0 ;; esac
      if [ "$log_now" != "${log_seen:-}" ]; then
        log_seen=$log_now
        silent_since=$SECONDS
      fi
      silent=$(( SECONDS - ${silent_since:-$SECONDS} ))
      [ "$silent" -ge 0 ] || silent=0
      loop_emit heartbeat phase="$phase" elapsed="$(fmt_elapsed "$elapsed")" \
        log_bytes="$log_now" \
        changed="$(git -C "$LOOP_WORKTREE" status --porcelain 2>/dev/null | wc -l | tr -d ' ')" \
        commits="$(git -C "$LOOP_WORKTREE" rev-list --count "${base:-HEAD}..HEAD" 2>/dev/null || printf 0)" \
        silent="$(fmt_elapsed "$silent")" --stderr
      # A stall is named once per crossing, into the transcript the item keeps: a line a reader of the blocked item meets
      # rather than one only a live watcher ever saw. It says nothing about *why* the child is quiet — that is the tool
      # call the stream's last event names — and it decides nothing: the child is not ended by it.
      stall_after=$(loop_conf_value LOOP_HEARTBEAT_STALL_SECONDS)
      case "$stall_after" in ''|*[!0-9]*) stall_after=300 ;; esac
      if [ "$stall_after" -gt 0 ] && [ "$silent" -ge "$stall_after" ] && [ "$stall_named" -eq 0 ]; then
        stall_named=1
        loop_emit heartbeat-stall phase="$phase" silent="$(fmt_elapsed "$silent")" log="$2" --stderr
      elif [ "$stall_after" -gt 0 ] && [ "$silent" -lt "$stall_after" ]; then
        stall_named=0
      fi
    done ) >&2 &
  hb=$!
  active_hb=$hb
  # The wait ends on the **child's own completion record**, not on `kill -0` of its pid and not on `wait`: a child
  # that the shell has already reaped answers nothing, and a `wait` on a pid bash no longer tracks returns no
  # status, so a poll that believes the child is gone can leave the run blocked behind a `wait` for ever. Measured
  # 2026-10-20/21 (issue #227): fourteen runs sat inside this poll with only a `sleep` child, printing a heartbeat
  # every 30 s for up to 4 h 52 min — 606 lines, `log 0 B`, and not one `LOOP-TIMEOUT` line, although the cap was
  # 2700 s. The subshell writes its own status when it returns, which is the one event the run can wait for.
  last_second=""
  while [ ! -e "$status_file" ]; do
    # Both clocks this wait enforces — the cap and the run's deadline — are whole seconds, and so is the turn count
    # of the third bound below, so all three are read once per second and not once per look (issue #259, #686): a
    # `date`, a `jq` and a `grep` per wake-up would spend on forks what the finer
    # granularity buys back. The guard is one line on purpose — the checks below keep the indentation they had, so
    # the records that name them (`23.1`, `23.2`) still quote them (issue #264).
    if [ "$SECONDS" = "$last_second" ]; then sleep "$poll"; continue; fi
    last_second=$SECONDS
    now=$(date +%s)
    # The run's own deadline bounds this wait too (issue #227). The deadline was consulted between items, so a
    # child was the one clock the run could not enforce: measured 2026-10-20, eleven of fifteen stuck runs were
    # past their own `--minutes 90` and the longest heartbeat read 291m30s, with no `LOOP-TIMEOUT` line and no
    # stop reason — the budget was spent invisibly. The bound is read from the run's own state, which is the
    # record `report.sh` and `state.sh next` read, so the gate and the report cannot disagree about the clock.
    deadline_epoch=$(jq -r '.run.deadlineEpoch // 0' "$LOOP_STATE_FILE" 2>/dev/null)
    case "$deadline_epoch" in ''|*[!0-9]*) deadline_epoch=0 ;; esac
    if [ "$deadline_epoch" -gt 0 ] && [ "$now" -ge "$deadline_epoch" ]; then
      ended_by=deadline
      timed_out=1
      kill_child_tree "$child"
      sleep 1
      kill -KILL -"$child" 2>/dev/null || true
      break
    fi
    # A child that has produced no stream event for this long is waiting, not working (issue #1387's sibling, measured
    # 2026-12-23): the children's own `durationMs` records show 97-99 % of their tool time inside `ctx_shell`, and the
    # longest single calls in four items were 600, 600 and 540 seconds — a child asleep, waiting for a file its own phase
    # cannot produce. The wall-clock cap below cannot see that: three sleeps of ten minutes fit inside a 45-minute cap.
    # The bound is deliberately generous — no legitimate tool call in this project reaches it, because the gate runs
    # outside the child — and a value of 0 declares no such bound.
    stall_cap=$(loop_conf_value LOOP_CHILD_STALL_MAX_SECONDS)
    case "$stall_cap" in ''|*[!0-9]*) stall_cap=1200 ;; esac
    # A tool call that changes nothing the item keeps is not progress (issue #1844). The clock below reads the
    # stream's mtime, and a worker's poll is `sleep 600; tail …`: one call every ten minutes, each writing the
    # stream inside the recorded window, so the clock never reaches its bound however long the poll runs — measured
    # 2026-12-30 on #1790, whose event stream ends on that call repeated, cut at the wall-clock cap instead.
    # The worktree is what the item keeps, so a phase that adds no changed file and no commit for the whole bound
    # is waiting, not working, whatever its stream says. Only the phases that write the tree are read this way:
    # the reviewer, the gate and the tail children never touch it, and their own clock is the mtime one.
    case "$phase" in
      worker|worker-rework|worker-tail)
        # Sampled no more than every 30 s, not every poll: one `git status --porcelain` costs ~53 ms on this
        # repository and `git rev-list` beside it roughly doubles that, so a per-second sample spends a tenth of a
        # core on each child and takes the index lock against the child's own writes (measured 2026-12-30, the
        # evening items ran slower than the morning's). The bound it feeds is 1800 s, so 30 s of granularity
        # costs nothing the guard can see.
        if [ "${progress_next:-0}" -le "$now" ]; then
          progress_next=$((now + 30))
          progress_sig=$(child_progress_sig "$LOOP_WORKTREE" "${base:-HEAD}" "$item_dir")
          if [ "${progress_sig:-}" != "${progress_last:-}" ]; then
            progress_last="$progress_sig"
            progress_at="$now"
          fi
        fi
        ;;
    esac
    if [ "$stall_cap" -gt 0 ]; then
      idle=$(child_stall_idle "$now" "$(stat -c %Y "$2" 2>/dev/null || printf '%s' "$now")" "${progress_at:-}")
      if [ "$idle" -ge "$stall_cap" ]; then
        ended_by=stall
        timed_out=1
        loop_emit child-stall-ended phase="$phase" silent="$(fmt_elapsed "$idle")" progress="${progress_last:-none}" --stderr
        kill_child_tree "$child"
        sleep 1
        kill -KILL -"$child" 2>/dev/null || true
        break
      fi
    fi
    if [ $(( now - started )) -ge "$cap" ]; then
      ended_by=cap
      timed_out=1
      kill_child_tree "$child"
      sleep 1
      kill -KILL -"$child" 2>/dev/null || true
      break
    fi
    # …and the bound that is not a clock (issues #686, #784): a child that has spent its role's turns is a decision,
    # and one more turn does not make it converge. It is read from the stream the child appends to and checked in the
    # same whole second as the two clocks, so the wait costs one `grep` per second and not one per look.
    if [ "$turns_max" -gt 0 ]; then
      turns=$(child_turns "${LOOP_CHILD_EVENTS:-}")
      if [ $(( turns - turns_base )) -ge "$turns_max" ]; then
        ended_by=turns
        timed_out=1
        kill_child_tree "$child"
        sleep 1
        kill -KILL -"$child" 2>/dev/null || true
        break
      fi
    fi
    # …and the bound on the checks the gate itself would run (issue #882). `LOOP_GATE_RUNS_MAX` bounds the gate's own
    # full runs, and the same work a child starts outside `gate.sh` met no bound: it was counted after that child had
    # ended, so nothing acted on it. The count is taken here, in the same whole second as the turns, from the lines the
    # stream has gained and by the rules the report already classifies with (`lib.sh`'s `child_check_calls` counts a
    # call that **runs** one of the programs the gate's checks start, less the gate's own run). A check the gate would
    # not re-run — the focused case an item's diagnosis owes — is not counted, so the iteration
    # `guidelines/BuildGate.md` §2a gives a child keeps its room.
    if [ "$checks_max" -gt 0 ]; then
      chk_read=$(child_check_calls "${LOOP_CHILD_EVENTS:-}" "$checks_done")
      chk_new=${chk_read%% *}
      chk_done=${chk_read##* }
      case "$chk_new" in ''|*[!0-9]*) chk_new=0 ;; esac
      case "$chk_done" in ''|*[!0-9]*) chk_done=$checks_done ;; esac
      checks_done=$chk_done
      checks_seen=$(( checks_seen + chk_new ))
      if [ "$checks_seen" -ge "$checks_max" ]; then
        ended_by=checks
        timed_out=1
        kill_child_tree "$child"
        sleep 1
        kill -KILL -"$child" 2>/dev/null || true
        break
      fi
    fi
    # …and the bound priced in what a turn costs rather than in how many there are (issue #760), read from the same
    # stream and in the same whole second as the turn count, so the wait pays one `wc` and one `jq` over the *new*
    # lines per second. The checkpoint names the reading once for every phase and, below the stop, splits the item's
    # worker into a continuation (issue #856, the check below). The recorded maximum ends the child, because past it
    # every further turn costs several times the first and that is a decision, not a slower convergence. Both are off
    # at `0`, which is why the whole block is skipped when neither key is recorded.
    if [ "$item_context_warn" -gt 0 ] || [ "$ctx_bound" -gt 0 ]; then
      ctx_prev=$ctx_lines
      ctx_read=$(child_context "${LOOP_CHILD_EVENTS:-}" "$ctx_lines")
      ctx_new=${ctx_read%% *}
      ctx_lines=${ctx_read##* }
      case "$ctx_new" in ''|*[!0-9]*) ctx_new=0 ;; esac
      case "$ctx_lines" in ''|*[!0-9]*) ctx_lines=0 ;; esac
      # A stream that rotated under this child left the count it was seeded with above the file's own: the seed is
      # re-anchored at this child's `session` event, which is the boundary between the children before it and this one
      # (issue #1010). The re-read then covers this child's lines from that boundary, and a rotation that took the
      # child's own event with it leaves the count where the refusal put it — this child's remaining lines only.
      if [ "$ctx_lines" -lt "$ctx_prev" ]; then
        ctx_anchor=$(child_session_line "${LOOP_CHILD_EVENTS:-}")
        if [ "$ctx_anchor" -gt 0 ]; then
          ctx_read=$(child_context "${LOOP_CHILD_EVENTS:-}" "$((ctx_anchor - 1))")
          ctx_new=${ctx_read%% *}
          ctx_lines=${ctx_read##* }
          case "$ctx_new" in ''|*[!0-9]*) ctx_new=0 ;; esac
          case "$ctx_lines" in ''|*[!0-9]*) ctx_lines=0 ;; esac
        fi
      fi
      if [ "$ctx_new" -gt "$ctx_max" ]; then ctx_max=$ctx_new; fi
      if [ "$item_context_warn" -gt 0 ] && [ "$ctx_warned" -eq 0 ] && [ "$ctx_max" -ge "$item_context_warn" ]; then
        ctx_warned=1
        loop_emit context-warn ctx="$ctx_max" warn="$item_context_warn"
      fi
      if [ "$ctx_bound" -gt 0 ] && [ "$ctx_max" -ge "$ctx_bound" ]; then
        ended_by=context
        timed_out=1
        kill_child_tree "$child"
        sleep 1
        kill -KILL -"$child" 2>/dev/null || true
        break
      fi
      # …and the checkpoint above the stop is taken rather than only printed (issue #856): the item's first worker is
      # the phase whose session the checkpoint can split, and the continuation #851 landed is the child it is handed
      # to. It is taken only when that child has left work in the tree, because a continuation is the kept patch applied
      # onto the branch's `HEAD` — with nothing to apply, the split would cut an item at 90 000 that the recorded stop
      # of 200 000 would have let run on, which is the bound #836 refused to lower. The tree is read in the same whole
      # second as the reading and not on every look (the wait looks twenty times a second), so a worker that writes its
      # change after the crossing is split on its next reading rather than missed. The stop's check stands first, so a
      # reading already past it is named by the stop.
      # The phase test keeps the ceiling structural: a rework round, a gate, a tail and a review round run on to their
      # own bound — and so does the continuation the split hands the item to. #1022 extended this test to the
      # continuation (reversed by issue #1074) and the reading it then measures is not the item's shape but the
      # re-reading of it: a continuation
      # is a **fresh session**, so it pays the baseline again and reads the same documents the first worker spent its
      # window on, and a checkpoint applied to it ends it on the reading the split was made to carry over. Measured on
      # 2026-11-24, the first four items after `LOOP_TOOL_RESULT_AGE_TURNS=0`: every worker crossed 90 000 by a few
      # hundred tokens (90 188, 90 147, 90 532, 91 140) and each continuation crossed the same value ~2 minutes later
      # on its own re-reading, so #956 wrote `too-wide` for three items whose size nobody had measured — two of them
      # with their work still uncommitted in the tree. The continuation's bound is the stop (`LOOP_ITEM_CONTEXT_MAX`),
      # which is the reading the item's size is judged by, and `LOOP_ITEM_CONTINUATIONS_MAX` still keeps the chain from
      # becoming a loop that never ends an item.
      if [ "$item_context_warn" -gt 0 ] && [ "$ctx_max" -ge "$item_context_warn" ] &&
         case "$phase" in worker-prompt) true ;; *) false ;; esac; then
        ctx_has_work=0
        if [ -n "$(git -C "$LOOP_WORKTREE" status --porcelain 2>/dev/null)" ]; then ctx_has_work=1; fi
        if [ "$ctx_has_work" -eq 1 ]; then
          ended_by=checkpoint
          timed_out=1
          kill_child_tree "$child"
          sleep 1
          kill -KILL -"$child" 2>/dev/null || true
          break
        fi
      fi
    fi
    # …and the one condition that is not a bound at all (issue #795): the record this wait ends on is written by
    # this shell's own subshell, so a `kill -0` on that pid is the only reading that tells a child still working
    # from a child whose writer was killed before it wrote the record. It is taken only while the record is absent,
    # and used only to end the wait: what #227 measured was a poll that believed a child gone — a pid the shell had
    # already reaped answers nothing, and a `wait` on it returns no status — so this reading never waits on the pid.
    # Measured 2026-11-06: the run started at 06:27:14Z was reparented to `systemd --user` when the session that
    # owned it died, sat in this poll 17 minutes into a 600-minute budget with its lock still held and its item still
    # `agent/in-progress`, and the cap would have ended the wait at 45 minutes — an item blocked for a dead child,
    # and a lock that would have refused every run after it.
    if [ ! -e "$status_file" ] && ! kill -0 "$child" 2>/dev/null; then
      ended_by=writer
      timed_out=1
      break
    fi
    sleep "$poll"
  done
  rc=0
  [ -e "$status_file" ] && rc=$(cat "$status_file" 2>/dev/null || printf 0)
  case "$rc" in ''|*[!0-9]*) rc=1 ;; esac
  # Nothing is left to a bare `wait`: a child that is still there after its own record was written, or after the
  # cap ended it, is ended here by pid, and the loop does not block on the shell's job table.
  if kill -0 "$child" 2>/dev/null; then loop_end_pid "$child"; fi
  active_child=""
  if [ "$timed_out" -eq 1 ]; then
    if [ "$ended_by" = deadline ]; then
      deadline_cut=1
      # The clock that ended this child is the run's budget, and the transcript says which one: "exceeded 58 s"
      # alone would name a cap that had 3 600 s to run, and the next run must read the deadline as the stop
      # instead of "the state being replaced never recorded a stop reason" (issue #227). The `LOOP-TIMEOUT` line
      # stays, because it is the one machine-readable line the run reads as its own timeout.
      deadline_at=$(jq -r '.run.deadlineAt // "an unrecorded time"' "$LOOP_STATE_FILE" 2>/dev/null)
      printf 'LOOP-TIMEOUT: the child exceeded %s s — the run%ss deadline at %s ended it and everything it started\n' \
        "$(( $(date +%s) - started ))" "'" "$deadline_at" >> "$2"
      printf 'LOOP-DEADLINE: the run%ss deadline passed at %s — the child running then was ended after %s s\n' \
        "'" "$deadline_at" "$(( $(date +%s) - started ))" >> "$2"
      stop_run "deadline passed at $deadline_at — the child running when it passed was ended"
    elif [ "$ended_by" = turns ]; then
      # The line the item's block is recorded from, and it says why in the item's own words: the bound, the role and the
      # key it is recorded in, and the count that reached it, so a person reading the blocked item does not have to
      # re-derive from a clock that had minutes left that the child was ended for what it spent (issue #686), nor
      # guess which phase had spent the item's pot (issue #784).
      printf 'LOOP-TIMEOUT: the child reached the recorded turn bound of %s turns (%s for the %s role) after %s turn(s) — the run ended it and everything it started\n' \
        "$turns_max" "LOOP_CHILD_TURNS_MAX_$(printf '%s' "$role" | tr '[:lower:]-' '[:upper:]_')" "$role" \
        "$(( $(child_turns "${LOOP_CHILD_EVENTS:-}") - turns_base ))" >> "$2"
    elif [ "$ended_by" = checks ]; then
      # The refusal `gate.sh` gives a second full run, made of the same reading (issue #882): the checks a child runs
      # by hand are the gate's own work, and past the recorded number a further one is not a measurement. The line
      # names the bound, its key and the count that reached it, as the turn bound's line does — the calls themselves
      # are in this transcript's stream, which is where the gate's own refusal cannot point.
      printf 'LOOP-TIMEOUT: the child reached the recorded check bound of %s checks (LOOP_CHILD_CHECKS_MAX) after %s check(s) — the run ended it and everything it started; those checks are the gate\047s own work and the gate runs them once\n' \
        "$checks_max" "$checks_seen" >> "$2"
    elif [ "$ended_by" = context ]; then
      # The reading the bound took, in the transcript the item is blocked on (issue #760), for the reason the turn
      # bound's line carries its count: a person reading the blocked item must not have to re-derive from an exit
      # status, on a clock with minutes left, which number ended the child. `LOOP-TIMEOUT` is the line the run reads
      # as its own timeout, so the reviewer-round and pre-gate paths that already read a cut transcript keep working.
      printf 'LOOP-TIMEOUT: the child reached the recorded context bound of %s tokens (%s) at %s tokens — the run ended it and everything it started\n' \
        "$ctx_bound" "$ctx_bound_key" "$ctx_max" >> "$2"
    elif [ "$ended_by" = checkpoint ]; then
      # The checkpoint a fresh session is the cheaper half of (issue #760) is the split this run takes (issue #856),
      # and the line says so: the key, the recorded value and the reading, in the same shape the stop's line has, so
      # the continuation block below reads which one ended the child from one line and no second reading of the stream.
      printf 'LOOP-TIMEOUT: the child reached the recorded context checkpoint of %s tokens (%s) at %s tokens — the run ended it and everything it started\n' \
        "$item_context_warn" LOOP_ITEM_CONTEXT_WARN "$ctx_max" >> "$2"
    elif [ "$ended_by" = writer ]; then
      # The event this wait ends on can only be written by a process that is running, so a writer that is gone is
      # the reason the wait ended — and the item's note must not read as a clock that fired (issue #795). The line
      # is the one the run reads as its own timeout, which is what records the item `blocked` with `bound` as its
      # mechanism instead of an escalation nobody asked for.
      printf 'LOOP-TIMEOUT: the child\047s writer (pid %s) vanished before it wrote its completion record — the run ended the wait\n' \
        "$child" >> "$2"
    else
      printf 'LOOP-TIMEOUT: the child exceeded %s s (%s) — the run ended it and everything it started\n' \
        "$cap" "$cap_key" >> "$2"
    fi
    # …and "everything it started" is more than the group: a descendant that gave itself its own session
    # (`setsid`) is a member of no group the signals above reach, so it kept mutating and restoring the
    # worktree for seven minutes after a run had recorded the child as ended, its last restore leaving that
    # tree dirty for the next run (measured 2026-10-22, issue #272). A survivor still names the tree it works
    # in as its working directory, which is the test `loop_pids_under` already owns (#213, #233), and each
    # process the sweep ends is named in the transcript a reader of the blocked item is handed.
    sweep=$(loop_end_pids_under "$LOOP_WORKTREE")
    if [ -n "$sweep" ]; then
      printf '%s\n' "$sweep" | sed 's/^/LOOP-ENDED: /' >> "$2"
    fi
    # …and the work it left is written down before the run moves on (issue #308): the item's own worker and the
    # rework worker of a refusing round both end here, both name the item the tree belongs to, and the tree itself is
    # still kept exactly as the child left it — the patch is a record *beside* it, never a replacement.
    keep_leftovers "$issue"
    if [ -n "$leftover_patch" ]; then
      printf 'LOOP-LEFTOVERS: %s — the work this run ended is kept there\n' "$leftover_patch" >> "$2"
      # …and this run now knows it may discard that tree to start its next item, because the record beside it is
      # one this run wrote (issue #664, the mid-run start refusal).
      own_leftovers="$own_leftovers$issue "
    fi
    rc="$LOOP_CHILD_TIMEOUT"
  fi
  : > "$stop"
  wait "$hb" 2>/dev/null
  active_hb=""
  rm -f "$stop"
  loop_emit child-finished phase="$phase" elapsed="$(fmt_elapsed $(( $(date +%s) - started )))" exit="$rc" \
    log_bytes="$(wc -c < "$2" 2>/dev/null || printf 0)"
  after=$(project_state)
  # What the in-time reading found, appended to the child's transcript so the item carries it: the paths as they
  # first differed, and the processes alive then with the ones of this child's own tree marked.
  outside_write_attributed=""
  outside_write_note=""
  if [ -s "$2.outside-write" ]; then
    outside_write_note=$(sed -n 's/^LOOP-OUTSIDE-WRITE-FIRST: //p' "$2.outside-write" | head -1)
    outside_write_attributed=$(sed -n 's/^LOOP-OUTSIDE-WRITE-ALIVE: .* · attributed=//p' "$2.outside-write" | head -1)
    case "$outside_write_attributed" in none|'') outside_write_attributed="" ;; esac
    cat "$2.outside-write" >> "$2"
  fi
  # The patch is taken in every phase, not only when the reading differs (issue #1099): a write under the ignored
  # change records is invisible to `project_state_differs`, so a writer called from inside that condition could never
  # carry it. The function writes nothing when the phase left nothing, and the line below still speaks only of a
  # difference the comparison saw — carrying a path is not recording one.
  outside_write_patch_of "$phase"
  if project_state_differs "$before" "$after"; then
    outside_write_line "$before" "$after" >> "$2"
    [ -n "$outside_write_note" ] ||
      outside_write_note="the project tree changed while this process ran: $(outside_write_clause_of "$before" "$after")"
    # The note the run records names the file the difference is kept in, so the reading a person meets on the
    # transcript leads to the diff instead of to a second reading of a tree nobody vouched for (issue #1092).
    [ -z "${outside_write_patch:-}" ] ||
      outside_write_note="$outside_write_note; the difference is kept in $outside_write_patch"
    # …and the difference is taken back, not only recorded (issue #1098): the next round's start-time check reads this
    # same tree and refuses on a path it cannot place, so the round that made it removes it. The record above is
    # written first, so the item still carries what the round took back and a person can act on it.
    restore_project_difference "$2" "$before" "$after" "$outside_write_patch" || true
  fi
  return "$rc"
}

# The gate is where the item's first child ends (issue #744). Measured on the archive (`python3 tools/loop-spend.py`,
# 2026-11-02): of the 274 sessions that ran a gate, 1.43 B of their 1.83 B tokens were charged **after** the first
# `LOOP-GATE` line — 13 700 turns at 104 k of context per turn, against 7 868 at 52 k before it — because everything
# the derivation had put into that session (the whole of Phase A, the plan, the focused rounds, the tool results each
# of them injected) is re-read on every turn of the archive-and-evidence tail it then performs. The tail is the same
# work whatever happened before the gate: it reads the change's `tasks.md`, the gate's line and its own failing
# output, so it is a **fresh child**, charged the project's baseline once instead of the first child's context once
# per turn. What the first child found travels as prompt values — the change, the root cause, the red test and the
# gate's line — so the tail re-derives none of it; and `tail_after_gate` returns non-zero when the report carries no
# gate line at all (a skip, a falsification, a child the run ended), because then there is no tail to run.
#
# The gate's own console is cut out of the first child's stream here, once: its tool output lives in the item's
# event file (`tool_execution_end` is what the gate printed), and its closing answer in its report. Both are bounded,
# because a child that re-read a 200-line transcript on every turn is what this split exists to stop paying for —
# `jq` and a `tail` cost the run two forks, and no turn of the tail is charged for the rest.
tail_after_gate() { # tail_after_gate <gate report> <tail prompt> <tail report> — sets tail_started, tail_exit
  local gate_report="$1" prompt="$2" report="$3" gate change_name root_cause red_test tasks output archived_change
  gate=""
  gate=$(report_field "$gate_report" LOOP-GATE)
  [ -n "$gate" ] || return 1
  change_name=$(report_field "$gate_report" LOOP-CHANGE)
  root_cause=$(report_field "$gate_report" LOOP-ROOT-CAUSE)
  red_test=$(report_field "$gate_report" LOOP-RED-TEST)
  # The tasks the change planned, as the path it sits at — the one file the tail reads to know what the gate was
  # verifying. The change is completed before the gate and therefore archived by the time the tail runs (issue #837),
  # so both names are read: the archived directory of that change first, and the unarchived one for a tree the run
  # hands a change the archive step could not move. A gate report that names no change the tree holds says so instead
  # of handing the child a path that is not there.
  tasks="none — the gate report names no change whose tasks.md this tree holds"
  case "$change_name" in
    ''|-) ;;
    *) archived_change=$(loop_change_archive_dir "$worktree" "$change_name")
       if [ -n "$archived_change" ] && [ -f "$worktree/$archived_change/tasks.md" ]; then
         tasks="$worktree/$archived_change/tasks.md"
       elif [ -f "$worktree/$changes_family/$change_name/tasks.md" ]; then
         tasks="$worktree/$changes_family/$change_name/tasks.md"
       fi ;;
  esac
  output="${report%.md}-gate-output.txt"
  {
    printf '# the gate child\047s tool output, where the gate it ran printed — the last 200 lines\n'
    if [ -n "${LOOP_CHILD_EVENTS:-}" ] && [ -f "$LOOP_CHILD_EVENTS" ]; then
      jq -r 'select(.type == "tool_execution_end")
             | [.result?.content[]? | select(.type == "text") | .text? // empty] | join("\n")' \
        "$LOOP_CHILD_EVENTS" 2>/dev/null | tail -n 200
    fi
    printf '\n# the gate child\047s own closing answer\n'
    tail -n 200 "$gate_report" 2>/dev/null
  } > "$output" 2>/dev/null || : > "$output"
  render_prompt "$LOOP_DIR/prompts/worker-tail.md" "$prompt" \
    "ISSUE=$issue" "CHANGE_ROOT=$worktree" "WORK_PACKAGE=$package" "EVIDENCE_DIR=$item_dir" \
    "SCRATCH_DIR=${scratch_dir:-$item_dir/scratch}" \
    "BASE=$base" "WORKER_SKILLS=$LOOP_WORKER_SKILLS" "GATE_CLAIM=$gate" "GATE_OUTPUT=$output" \
    "CHANGE_NAME=${change_name:--}" "TASKS_PATH=$tasks" "ROOT_CAUSE=$root_cause" "RED_TEST=$red_test"
  tail_started=1
  run_child "$prompt" "$report"
  tail_exit=$?
  return 0
}

# The sentence the worker reads about the branch it was handed (#1586): an item whose request no longer takes the base
# starts on that attempt's branch, and its first turn is the rebase. Every other item is told the branch takes the base,
# so the prompt's line is always filled and never depends on a template being conditional.
rework_brief() {
  local branch paths
  case "${issue:-}" in ''|*[!0-9]*)
    cat "$LOOP_DIR/prompts/rework-none.md" 2>/dev/null || true; return 0 ;;
  esac
  branch=$(jq -r --argjson i "$issue" '(.queue[]? | select(.issue == $i) | .rework // "")' "${LOOP_STATE_FILE:-/dev/null}" 2>/dev/null || true)
  [ -n "$branch" ] || { cat "$LOOP_DIR/prompts/rework-none.md" 2>/dev/null || true; return 0; }
  paths=$(jq -r --argjson i "$issue" '[(.excluded // [])[] | select(.issue == $i) | select((.mechanism // "") == "conflict-rework") | .paths] | .[0] // ""' "${LOOP_STATE_FILE:-/dev/null}" 2>/dev/null || true)
  sed -e "s|@BRANCH@|$branch|g" -e "s|@BASE@|${base:-the base}|g" -e "s|@PATHS@|${paths:-its own}|g" \
    "$LOOP_DIR/prompts/rework-brief.md" 2>/dev/null || true
  return 0
}

# The item arm's worker: the work package, the two prompts rendered beside it, the child and the step that records its
# exit (issue #1226). `phases.tsv`'s row at order 4 has named `child.sh` since #1183, and the body stood in the entry
# until this unit lifted it, the way the pre-screen and worktree arms were lifted before it (#1183, #1185).
#
# The entry keeps the `progress item` site that reports the phase, so the arm emits nothing itself: it leaves the names
# the site and the arms below it read (`package`, `worker_report`, `worker_prompt`, `worker_exit`, `events_file`,
# `item_ledger`, `fingerprint`, `change_path`, `change_readiness`, `started`, `continuation_too_wide`,
# `continuation_phases`) and returns the child's own status. Nothing in the body changes behaviour: what moved is where
# it stands, so the child the arm starts is the child the entry started.
worker_phase() { # worker_phase → the item's package, its two prompts, the child's run and the step it ended on
  # The event file of this item's children. Its contents decide what the report can say an item cost, so the
  # path is the run's to name, inside the item's own directory, and it is removed here for the same reason the
  # per-child progress marker is: a run that starts the item again must not inherit a previous attempt's spend.
  # Nothing else about it is the run's — a child that writes no stream leaves no file, and the report says `-`.
  events_file="$item_dir/events.jsonl"
  rm -f "$events_file"
  export LOOP_CHILD_EVENTS="$events_file"
  # The ledger of what this item's children were handed, named beside the stream it is written with (the adapter puts it
  # there and hands every child the same path as `LOOP_TOOL_RESULT_LEDGER`): a continuation is a **new** session on the same
  # tree, so not one path its first process read is in its context, and this file is the only record of them the second
  # process can be pointed at — the prompt names it, so that child asks for a passage instead of re-reading what the item
  # already holds (issue #1084).
  item_ledger="$item_dir/tool-result-ledger.tsv"
  package="$item_dir/work-package.md"
  fingerprint=$(printf '%s' "$issue_json" | jq -r '.body // ""' | { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else cksum | tr -d ' '; fi; } | cut -c1-16)
  # The item's text reaches the child inside a delimited data field, never in an instruction position
  # (D10): the work package is a file, and the prompt names its path instead of inlining it.
  # The prepared change reaches the child as the third delimited block of its package, with the readiness verdict
  # read again for the copy in the worktree — the copy is what the child applies, so the copy is what is judged.
  change_path=""
  change_readiness=""
  if [ -n "$item_change" ]; then
    change_path="$worktree/$changes_family/$item_change"
    change_readiness=$(change_readiness_of "$change_path")
  fi
  printf '%s' "$issue_json" |
    issues_core WorkPackage --profile "$(loop_profile)" --issue - \
      --fingerprint "$fingerprint" --provenance "issue #$issue" \
      --change "${item_change:-}" --change-path "$change_path" --change-readiness "$change_readiness" > "$package" ||
    loop_die "run: could not render the work package for #$issue"

  # What the prompt does not carry, and why it is one file (issue #1082): the long form of the three blocks a worker
  # consults — the rule routing, what its shell refuses, and how a measurement is taken and calls batched — is
  # rendered as its own file beside the prompt, which names it, so that the prompt a turn re-reads is not the whole of
  # what the item must be told. It is rendered once per item, with the same pairs as the prompt it belongs to, so a
  # placeholder added there is filled here too; the round-2 prompt below names this same copy.
  render_prompt "$LOOP_DIR/prompts/worker-reference.md" "$item_dir/worker-reference.md" \
    "GATE_STEP=$(gate_step_text "$pre_gate")" \
    "ISSUE=$issue" "CHANGE_ROOT=$worktree" "WORK_PACKAGE=$package" "EVIDENCE_DIR=$item_dir" \
    "SCRATCH_DIR=$scratch_dir" \
    "BASE=$base" "GATE_CMD=$LOOP_GATE_CMD" "MEASURE_CMD=$measure_cmd" "WORKER_SKILLS=$LOOP_WORKER_SKILLS" \
    "CLASS=$class" "PROPOSE_CLASS=$propose_class"
  render_prompt "$LOOP_DIR/prompts/worker.md" "$item_dir/worker-prompt.md" \
    "GATE_STEP=$(gate_step_text "$pre_gate")" \
    "WORKER_REFERENCE=$item_dir/worker-reference.md" \
    "ISSUE=$issue" "CHANGE_ROOT=$worktree" "WORK_PACKAGE=$package" "EVIDENCE_DIR=$item_dir" \
    "SCRATCH_DIR=$scratch_dir" \
    "BASE=$base" "GATE_CMD=$LOOP_GATE_CMD" "MEASURE_CMD=$measure_cmd" "WORKER_SKILLS=$LOOP_WORKER_SKILLS" \
    "CLASS=$class" "PROPOSE_CLASS=$propose_class" "REWORK_BRIEF=$(rework_brief)"
  worker_prompt_bound_check "$item_dir/worker-prompt.md" worker

  started=$(date +%s%3N)
  # The report the item is read from: the worker's, or the continuation's when this run ended that worker at its context
  # bound and continued the item itself (issue #851). Everything after this line reads `$worker_report`/`$worker_exit`,
  # never the path, so the continuation needs no arm of its own below.
  worker_report="$item_dir/worker-report.md"
  worker_prompt="$item_dir/worker-prompt.md"
  # Whether the continuation this run started was ended at the same ceiling the worker it continued met, and what that
  # child listed when it was (issue #956): read where the continuation ends and decided by the outcome arms below.
  continuation_too_wide=0
  continuation_phases=""
  run_child "$item_dir/worker-prompt.md" "$worker_report"
  worker_exit=$?
  loop_state step A --name worker --status "$(if [ "$worker_exit" -eq 0 ]; then printf ok; else printf fail; fi)" \
    --note "exit $worker_exit" >/dev/null
}

# The item's continuation: the run's own deadline, the patch the ended child left, the step that child ended on and the
# prompt the next one is started from (issue #1227). `phases.tsv`'s row at order 5 has named `child.sh` since #1183, and
# the body stood in the entry until this unit lifted it, the way the pre-screen, the worktree and the worker arms were
# lifted before it (#1183, #1185, #1226).
#
# The lift is one step of the chain in two bodies: `continuation_prep` decides whether this attempt continues at all and
# prepares what it is made of, and `continuation_phase` starts the child, records the step it ended on and answers
# whether the chain goes on — its non-zero answer is the chain's end. Nothing in either body changes behaviour: what
# moved is where it stands, so the child the pair starts is the child the entry started.
continuation_prep() { # continuation_prep → the attempt this step makes: its patch, its reason, its step and its prompt
  # A chain is continued while the run's own deadline has not passed (issues #829, #785): a continuation started after
  # it would be ended on its first second, replacing the bound's own reason with the clock's.
  continuation_continue=0
  deadline_epoch=$(jq -r '.run.deadlineEpoch // 0' "$LOOP_STATE_FILE" 2>/dev/null)
  case "$deadline_epoch" in ''|*[!0-9]*) deadline_epoch=0 ;; esac
  if [ "$deadline_epoch" -gt 0 ] && [ "$(date +%s)" -ge "$deadline_epoch" ]; then
    progress note "#${issue} is not continued: the run's own deadline has passed, so a continuation would be ended on its first second and would replace the bound's reason with the clock's"
    return 0
  fi
  # The patch this child left, read before `worktree.sh` runs: the step applies exactly that file, and the item's
  # note names it (the run's own record of the work, kept beside the tree as #754 leaves it — nothing is committed).
  continuation_patch="$leftover_patch"
  continuation_resume=0
  # Which reading ended the child decides the step a reader sees (issue #856): the stop's continuation is
  # `worker-continuation` (issue #851) and the checkpoint's is `worker-checkpoint`, so the two splits are told apart
  # in the ledger and the applier's sentence names the one that fired. The line read here is the one `run_child`
  # wrote, not a second reading of the stream.
  continuation_step=worker-continuation
  continuation_reason=bound
  case "$(report_field "$worker_report" LOOP-TIMEOUT 2>/dev/null)" in
    *"the recorded context checkpoint of"*) continuation_step=worker-checkpoint; continuation_reason=checkpoint ;;
  esac
  bash "$LOOP_DIR/worktree.sh" continue-item "$issue" "$continuation_reason" > "$item_dir/continuation-resume.log" 2>&1 || continuation_resume=$?
  case "$continuation_resume" in
    0)
      # What the patch holds, in the child's own terms: the files and the hunks are counted from the record, so a
      # continuation reads how much work stands in the tree instead of `git diff`-ing a tree a reviewer would then
      # have to trust.
      continuation_files=$(grep -c '^+++ ' "$continuation_patch" 2>/dev/null || printf 0)
      continuation_hunks=$(grep -c '^@@' "$continuation_patch" 2>/dev/null || printf 0)
      continuation_paths=$(sed -n 's#^+++ b/#  - #p' "$continuation_patch" 2>/dev/null | head -20)
      conclusions_value_of
      render_prompt "$LOOP_DIR/prompts/worker-continuation.md" "$item_dir/worker-prompt-continuation.md" \
        "CONCLUSIONS=$conclusions_value" \
        "GATE_STEP=$(gate_step_text "$pre_gate")" \
        "ISSUE=$issue" "CLASS=$class" "PROPOSE_CLASS=$propose_class" \
        "REWORK_BRIEF=$(rework_brief)" \
        "CHANGE_ROOT=$worktree" "WORK_PACKAGE=$package" "EVIDENCE_DIR=$item_dir" \
        "LEDGER=$item_ledger" "SCRATCH_DIR=$scratch_dir" "BASE=$base" "GATE_CMD=$LOOP_GATE_CMD" \
        "MEASURE_CMD=$measure_cmd" "WORKER_SKILLS=$LOOP_WORKER_SKILLS" \
        "PATCH=$continuation_patch" "PATCH_FILES=$continuation_files" \
        "PATCH_HUNKS=$continuation_hunks" "PATCH_PATHS=$continuation_paths" \
        "BOUND_LINE=$(report_field "$worker_report" LOOP-TIMEOUT)"
      continuation_continue=1
      ;;
    2)
      # The patch does not apply to the branch's HEAD: nothing is continued and nothing is discarded silently —
      # `continue-item` records the non-apply with the item, and the outcome below leaves it `cut` with that note.
      progress note "#${issue} is not continued: the work its ended worker left does not apply onto the branch's HEAD, so the item keeps the cut for the next run — see $item_dir/continuation-resume.log"
      ;;
    *)
      progress note "#${issue} is not continued: no kept patch was found to apply — see $item_dir/continuation-resume.log"
      ;;
  esac
  return 0
}

continuation_phase() { # continuation_phase → the child this attempt starts and the step it ended on; non-zero ends the chain
  [ "$continuation_continue" -eq 1 ] || return 1
  run_child "$item_dir/worker-prompt-continuation.md" "$item_dir/worker-continuation-report.md"
  worker_exit=$?
  worker_report="$item_dir/worker-continuation-report.md"
  worker_prompt="$item_dir/worker-prompt-continuation.md"
  # …and a ceiling this child met is the item's shape (issue #956): the run has now measured the item in two
  # children — the worker it continued and this continuation — so what the item does
  # not fit is its own size and not the phase's progress: the outcome arms below record the shaping verdict
  # `too-wide` — the hold a person shapes the item from — instead of a `cut` the next run re-enters at full size,
  # and the reason names the ceiling and what this child listed. The test is the one the first cut is read from,
  # so no new vocabulary is introduced to name a context split.
  if [ "$worker_exit" -eq "$LOOP_CHILD_TIMEOUT" ] && child_ended_by_context_bound "$worker_report"; then
    continuation_too_wide=1
    continuation_phases=$(continuation_listing "$worker_report")
  fi
  loop_state step A --name "$continuation_step" \
    --status "$(if [ "$worker_exit" -eq 0 ]; then printf ok; else printf fail; fi)" \
    --note "exit $worker_exit · from $continuation_patch, applied onto $(bash "$LOOP_DIR/worktree.sh" head 2>/dev/null | cut -c1-12)" >/dev/null
  # …and the chain stops on that reading (issue #956): the shape has been measured in two children, so a third
  # would spend the item's per-turn cost to learn what the first two already said. The session chain's own cap
  # (#1022) bounds a chain of *progress*; a ceiling is its own end and not a step of one.
  if [ "$continuation_too_wide" -eq 1 ]; then
    return 1
  fi
  return 0
}

empty_answer_prep() { # empty_answer_prep → empty_answer_ask 1 when the silence is asked once more, 0 when it is not
  # ── a change child that exited 0 and wrote no answer is asked once more (issue #970) ──────────────────
  #
  # `change_answered` is right that an empty report is not a verdict (#827), and the run's answer to it was to end
  # the item where it stood: measured 2026-11-18, item #892 spent 2 166 s and 6.29 Mtok, its `worker-report.md` was 0 B
  # with status 0 while a finished diagnosis stood beside it as `evidence-diagnosis.md`, and the item blocked
  # `child-failed` with no gate verdict at all (`child-failed`/`child-blocked` is the archive's largest stop class:
  # 5 of 18 items). Every other bound the run enforces already has a second chance — a checkpoint continues a cut
  # item, a leftover patch is applied where it fits, a cut item is resumed by the next run — and a child that exits 0
  # and writes twelve bytes too few is the cheapest of them to recover from: the tree is where the child left it and
  # the phase's own prompt is on disk.
  #
  # The relaunch composes **the checkpoint prompt** (`prompts/worker-continuation.md`), which already names the tree,
  # the leftover and what is still owed, so a retry is not a second definition of what a phase is asked — nothing new
  # is composed here, and the values are the ones the continuation renders with. It is asked **once**, and two silent
  # children in a row are a finding about the phase: the item then blocks with the attempt count in its reason.
  #
  # Three guards, each of them a sentence the item's own record already keeps:
  #   * `worker_exit -eq 0` — a child the **run** ended at a bound returns `LOOP_CHILD_TIMEOUT` (#224) and a report
  #     carrying `LOOP-TIMEOUT`/`LOOP-DEADLINE` is an answer to `change_answered`, so neither is retried: asking again
  #     would double a spend the run had already decided to stop.
  #   * `worker_write_decides -eq 0` — a change standing in a tree the run cannot vouch for decides the item where it
  #     is read (#800), and retrying it would read past that reading.
  #   * `retry_max -gt 0` and one entry of the same budget the other transient classes spend (`LOOP_RETRY_MAX`,
  #     `loop.conf`): a project that records `0` retries is a project that wants this shape left as it was, which is
  #     what `run#anEmptyAnswerOverACommitIsTheChangePhasesFailure` reads.
  #
  # …and one fact about the tree, which is what separates this silence from the one #752 retries: a tree that carries
  # nothing — HEAD at the run's base **and** a clean status, the shape a provider that refused every call leaves (#742)
  # — keeps the item-level retry it already has, which re-renders the **first** prompt. Both halves are read, because a
  # child's work is uncommitted until the run commits it below: a dirty tree at the base is work, and a clean tree past
  # it is work the child committed itself. The checkpoint composition below tells the child the tree it is handed already
  # holds that work, so it is only the honest prompt for a tree the phase moved.
  worker_head_now=$(bash "$LOOP_DIR/worktree.sh" head 2>/dev/null)
  worker_tree_work=""
  if [ "$worker_head_now" != "$base" ]; then
    worker_tree_work=1
  elif [ -n "$(git -C "$worktree" status --porcelain 2>/dev/null | head -1)" ]; then
    worker_tree_work=1
  fi
  empty_answer_ask=0
  # ── the post-mortem a silent child leaves (issue #1309) ─────────────────────────────────────────────────────────
  #
  # A child that exits **0** having written nothing leaves no artefact at all: the run's own `LOOP-TIMEOUT`,
  # `LOOP-DEADLINE` and `LOOP-LEFTOVERS` lines are written when the *run* ends a child, and this one ended itself. The
  # archive says how many: of the 383 finished items, 34 cuts carry no bound key, and 12 of those recorded
  # `metrics.piExit: 0` with an empty log — #1281 was held on two of exactly that shape (38 min, `log 0 B`). Without an
  # artefact the class cannot be sized, and a reader cannot tell a provider that stalled from a phase that never started.
  #
  # The three facts are the ones such a reader asks for, and the run holds all of them here: how long the process ran,
  # how many bytes it left on its log, and the last event the stream carried (or `none when the stream never opened`).
  # Nothing about the decision changes — the arms below still decide the item; this line only makes the decision legible.
  if [ "$worker_exit" -eq 0 ] && [ ! -s "${worker_report:-/dev/null}" ]; then
    child_last_event="none — the stream never opened"
    if [ -n "${LOOP_RUN_EVENTS:-}" ] && [ -s "$LOOP_RUN_EVENTS" ]; then
      child_last_event=$(tail -1 "$LOOP_RUN_EVENTS" 2>/dev/null | cut -c1-160)
    fi
    child_post_mortem="exit 0 after ${child_wall:-?} s, $(wc -c < "${worker_report:-/dev/null}" 2>/dev/null || printf 0) B on its log, last event: $child_last_event"
    loop_state step A --name empty-child --status fail --note "$child_post_mortem" >/dev/null 2>&1 || true
    progress note "#${issue} the change child left no answer — $child_post_mortem"
  fi
  if [ "$worker_exit" -eq 0 ] && [ "$worker_write_decides" -eq 0 ] && [ "$retry_max" -gt 0 ] && [ "$retry_spent_child_start" -lt "$retry_max" ] && [ -n "$worker_tree_work" ] && ! change_answered "$worker_report"; then
    answer_bytes=$(wc -c < "$worker_report" 2>/dev/null || printf 0)
    retry_spent_child_start=$((retry_spent_child_start + 1))
    change_answer_retried=1
    # The prompt names the tree and nothing it does not have: there is no patch, because the child was not ended and
    # nothing was kept — its work is the change root as it stands, uncommitted, which is exactly what `worktree.sh
    # end-item` would commit later.
    conclusions_value_of
    render_prompt "$LOOP_DIR/prompts/worker-continuation.md" "$item_dir/worker-prompt-retry.md" \
      "CONCLUSIONS=$conclusions_value" \
      "GATE_STEP=$(gate_step_text "$pre_gate")" \
      "ISSUE=$issue" "CLASS=$class" "PROPOSE_CLASS=$propose_class" \
        "REWORK_BRIEF=$(rework_brief)" \
      "BOUND_LINE=it exited 0 and wrote none of the lines the run reads ($answer_bytes B) — the phase answered, but its answer never reached its report" \
      "PATCH=none — the work that process left is the tree itself, uncommitted" \
      "PATCH_FILES=0" "PATCH_HUNKS=0" \
      "PATCH_PATHS=  - the change root as the first process left it" \
      "CHANGE_ROOT=$worktree" "WORK_PACKAGE=$package" "EVIDENCE_DIR=$item_dir" \
      "LEDGER=$item_ledger" "SCRATCH_DIR=$scratch_dir" "BASE=$base" "GATE_CMD=$LOOP_GATE_CMD" \
      "MEASURE_CMD=$measure_cmd" "WORKER_SKILLS=$LOOP_WORKER_SKILLS"
    loop_emit change-not-answer-retry bytes="$answer_bytes" --stderr
    empty_answer_ask=1
  fi
}

empty_answer_phase() { # empty_answer_phase → the child the silence is asked once more, and the step it ended on
  [ "$empty_answer_ask" -eq 1 ] || return 0
  run_child "$item_dir/worker-prompt-retry.md" "$item_dir/worker-report-retry.md"
  worker_exit=$?
  worker_report="$item_dir/worker-report-retry.md"
  worker_prompt="$item_dir/worker-prompt-retry.md"
  # The reading of the project tree `run_child` takes belongs to the child that just ended, so it is the retry's now:
  # a write this one made is read where the arms below read one, and the first child's reading stays in the step the
  # block above already recorded.
  worker_write_note="$outside_write_note"
  worker_write_attributed="$outside_write_attributed"
  worker_write_decides=0
  outside_write_decides && worker_write_decides=1
  loop_state step A --name worker-answer-retry --status ok \
    --note "exit 0 and no line the run reads (${answer_bytes} B) — the phase was asked once more, and the second asking (exit $worker_exit) wrote $(wc -c < "$worker_report" 2>/dev/null || printf 0) B" >/dev/null 2>&1 || true
}


# The three-part block the two worker prompts owe (issue #1751): the path the process before this child kept, or the
# word `absent` with the run's own record when it kept none — a continuation is told what it inherited, never handed an
# empty inheritance to re-derive. It stands at the item's own directory, which the run knows without the ended child's
# report, and the child a bound ends between turns printed none.
conclusions_value_of() { # → conclusions_value: the block's path, or `absent` and the run's record when there is none
  conclusions_value="$item_dir/conclusions.md"
  [ -f "$conclusions_value" ] && return 0
  conclusions_value="absent"
  loop_emit conclusions-absent
}

render_prompt() { # render_prompt <template> <out> [KEY=VALUE]…
  local template="$1" out="$2"; shift 2
  loop_render "$template" "$@" > "$out"
}

# The composed prompt's size against the bound the configuration records (issue #1082). A phase prompt is
# byte-identical for every item and is re-sent with **every turn** of the child it starts, so its size is not paid
# once: the worker's was 32 580 B, about 11.6 k of the 15 649 tok a turn was charged — near a quarter of the loop's
# spend — and no file recorded the number, so a prompt that grew was paid silently at every turn of every item.
# This reads the file the run has just rendered and, when it is over the bound, names both numbers on the run's own
# record and console in one call (`loop_emit`): a growth is a line a reader meets, never a silence.
#
# `0`, or a configuration that records no key, is no bound — the value every reader of these keys already knows — and
# a prompt that cannot be measured (a path that is not there, a `stat` that answers something other than a size) is
# not a refusal either: this rule reports, and it changes no verdict.
worker_prompt_bound_check() { # <rendered prompt> <phase the prompt is for>
  local prompt="$1" phase="$2" bytes bound
  [ -f "$prompt" ] || return 0
  bytes=$(stat -c %s "$prompt" 2>/dev/null) || return 0
  case "$bytes" in ''|*[!0-9]*) return 0 ;; esac
  bound=$(loop_conf_value LOOP_WORKER_PROMPT_MAX_BYTES)
  case "$bound" in ''|*[!0-9]*) return 0 ;; esac
  [ "$bound" -gt 0 ] || return 0
  [ "$bytes" -le "$bound" ] && return 0
  loop_emit worker-prompt-over-bound phase="$phase" bytes="$bytes" bound="$bound" --stderr
}

# The one section of `tools/loop/prompts/worker.md` that changes with the run's review shape (`{{GATE_STEP}}`). It is
# a section of the worker's own prompt and not a second worker prompt, because everything else about the child — the
# route, Phases A–C, the report block — is the same in both shapes and two copies of it would be two rules.
#
#   gate-own.md       the change child runs the gate; one child from the diagnosis to the gate (the shape an item
#                     worked with `--review off` keeps)
#   gate-deferred.md  the change child's session ends at the diff, a fresh child runs the gate (issue #758)
#
# The run substitutes this **first**: the section names `{{GATE_CMD}}` and `{{EVIDENCE_DIR}}` itself, so a section
# inserted after those pairs would hand the child a path called `{{GATE_CMD}}`.
gate_step_text() { # → the `{{GATE_STEP}}` section for the shape <on|off> asks for
  if [ "${1:-off}" = on ]; then cat "$LOOP_DIR/prompts/gate-deferred.md"; else cat "$LOOP_DIR/prompts/gate-own.md"; fi
}

# The readiness verdict line for the change the run handed an item, read again when the package is rendered: the
# item's answer is the copy in the worktree, so the copy is what is judged. A project that declares no check, or a
# path that is not there, is named on the line rather than left blank — the block quotes a verdict, not a promise.
change_readiness_of() { # <change dir> → the checker's one-line verdict
  local dir="$1" gate gate_path out line
  gate=$(jq -r '.checks.changeReady // ""' "$(loop_profile)" 2>/dev/null | head -1)
  if [ -z "$gate" ]; then
    printf 'LOOP-CHANGE-READY: refused gate-not-configured — the profile declares no checks.changeReady\n'
    return 0
  fi
  case "$gate" in
    /*) gate_path="$gate" ;;
    *) gate_path="$LOOP_ROOT/$gate" ;;
  esac
  if [ ! -f "$gate_path" ]; then
    printf 'LOOP-CHANGE-READY: refused gate-not-configured — checks.changeReady names %s and no file is there\n' "$gate"
    return 0
  fi
  out=$(bash "$gate_path" "$dir" 2>&1) || true
  line=$(printf '%s\n' "$out" | grep -m1 '^LOOP-CHANGE-READY:' || true)
  printf '%s\n' "${line:-LOOP-CHANGE-READY: refused change-unreadable=$dir — the check at $gate printed no verdict line}"
}

# The round's prompt, rendered once per attempt: the same contract and the same diff, only the file it is written
# to differs, so a retried answer is the same question asked again rather than a second review (#224).
# `CORRECTION_SCOPE`, `PRE_GATE` and `REVIEW_RESTART` are substituted **first**, not last: `loop_render` replaces
# one pair at a time on the template it has accumulated so far, and both sections name `{{DIFF_PATH}}` and
# `{{CHANGE_ROOT}}` themselves. A
# section inserted after those pairs would survive verbatim and hand the reviewer a file called `{{DIFF_PATH}}` — the
# round that exists to verify corrections pointing at a placeholder (item #245's round-1 review).
render_reviewer_prompt() { # render_reviewer_prompt <out file> [the corrections-only scope] [the pre-gate section] [the bounded-input section] [the restart section]
  render_prompt "$LOOP_DIR/prompts/reviewer.md" "$1" \
    "CORRECTION_SCOPE=${2:-}" "PRE_GATE=${3:-}" \
    "REVIEW_RESTART=${5:-}" \
    "REVIEW_INPUTS=${4:-}" \
    "ISSUE=$issue" "CHANGE_ROOT=$worktree" "DIFF_PATH=$diff_file" "DIFF_RANGE=$diff_base" "EVIDENCE_DIR=$item_dir" \
    "WORK_PACKAGE=${package:-}" \
    "REVIEW_EXCLUDE=${review_exclude_spec:-none}" "REVIEW_WALL_CLOCK=$(child_cap "$(child_role "$1")")"
}

# A review round the run's own bound ended is written on the branch as a **cut**, and the announcement of the same
# round is withdrawn in that one commit (issue #785): the branch is what a later run reads, and a round nobody
# answered beside a round the loop itself ended asks a person a question the loop already answered. Nothing is
# written for an item whose tree carries no archived change (`$change` empty) — there is no change to write against.
record_cut_round() { # <round>
  [ -n "${change:-}" ] || return 0
  bash "$LOOP_DIR/worktree.sh" record-review-round "$issue" "$change" "$1" cut >&2 ||
    loop_emit cut-unrecorded round="$1" change="$change" --stderr
}

# The same statement for the other child the run ends: the rework worker of a refusing round (issue #788). Its
# record stays beside the refusal it reworks, because the round *was* asked and answered — withdrawing it would
# leave a branch a later pre-screen reads as a question its owner owes an answer to, and that question is the
# decision slot the run spent on itself.
record_rework_cut() { # <round>
  [ -n "${change:-}" ] || return 0
  bash "$LOOP_DIR/worktree.sh" record-review-round "$issue" "$change" "$1" rework-cut >&2 ||
    loop_emit rework-cut-unrecorded round="$1" change="$change" --stderr
}

retry_delay_at() { # retry_delay_at <n> <delays> → the n-th delay, or the last one when there are fewer
  printf '%s\n' "$2" | awk -v n="$1" '{ v=$NF; for (i=1; i<=NF; i++) if (i==n) { v=$i; break } print v }'
}


# ── the round before the gate (issue #758) and the child it hands its findings to (issue #1230) ─────────
#
# The arm the entry used to hold inline, lifted beside the continuation and the empty-answer arms (#1229,
# #1230): the entry reports the phase, and the round reads the diff, restarts a cut reading, names a refusal and
# keeps its step; the gate child applies the blocking findings when there are any. `pre_gate_ready` is the one
# value that leaves this file — it says the round read a diff and nothing refused it.
pre_gate_round() { # no arguments: the round before the gate, and it sets $pre_gate_ready
  pre_gate_ready=0
  change_diff_ready=$(report_field "$gate_report" LOOP-DIFF-READY)
  change_gate_claim=$(report_field "$gate_report" LOOP-GATE)
  change_verdict=$(report_field "$gate_report" LOOP-VERDICT)
  if [ -n "$change_diff_ready" ] && [ -z "$change_gate_claim" ] && [ -z "$change_verdict" ] &&
    [ -z "$(report_field "$gate_report" LOOP-TIMEOUT)" ] &&
    [ -z "$(report_field "$gate_report" LOOP-DEADLINE)" ]; then
    # The change is committed before anything reads it: the round's diff is `git diff <base>..HEAD`, and work the
    # run has not committed is not that.
    bash "$LOOP_DIR/worktree.sh" end-item "$issue" "$slug" >/dev/null 2>&1 || true
    head_now=$(bash "$LOOP_DIR/worktree.sh" head 2>/dev/null)
    progress commit "the change child stopped at the diff — HEAD ${head_now:0:12} (base ${base:0:12})"
    # …and a child that stopped at the diff and left the tree at the run's base committed nothing (issue #797). The
    # outcome block's own arm names that reading and keeps its place as the invariant; what must not happen is
    # everything that arm would be paid for first — the reviewer, the gate child and the tail — on a tree there is
    # nothing to read, run a gate on or archive. Measured 2026-11-06 (`runs/2026-11-06T11:44:21Z.json`): a gate phase
    # is 20–22 min of a 40–50 min item, and eight items over the archive learned their tree was at the base only after
    # one was paid. A child that answered the diff marker did read the item, so what this leaves is the item's own
    # block and not the run's "could not start" stop that the same empty tree beside an answer with nothing in it is.
    if [ "$head_now" = "$base" ]; then
      empty_tree_reading="the item ends at this reading, before any gate child: the change child stopped at the diff and the tree is still at the base commit, so nothing was committed$(item_outside_write_clause)"
      loop_state step A --name empty-tree --status ok --note "$empty_tree_reading" >/dev/null 2>&1 || true
      progress note "$empty_tree_reading"
    fi
    if [ "$head_now" != "$base" ]; then
      # The round's diff, its file and the pathspec are the post-gate round's own: one reviewer contract, one diff.
      review_exclude_spec=$(loop_conf_value LOOP_REVIEW_EXCLUDE_PATHSPEC)
      diff_base="$base"
      diff_file="$item_dir/review-pre-gate.diff"
      write_review_diff "$diff_base" "$diff_file"
      # No round ran before this one, so the bound covers the two parts there are: the diff and the change's files.
      review_inputs=$(bound_review_inputs "$diff_file" "")
      review_input_cut_scale=$(review_input_scale_of "$diff_file")
      # ── the round is skipped when its own input is halved (issue #969) ────────────────────────────────────────
      #
      # A diff cut past half is one whose middle the round cannot see. The record does not make such a cut the cause
      # of the rounds that ended: of the three pre-gate rounds the run 2026-11-18T22:18Z ended at
      # `LOOP_CHILD_TURNS_MAX_REVIEWER_PRE_GATE=110`, none had its pre-gate input cut past half — while the cap cut
      # 5 of that run's 8 review inputs and `reviewer-pre-gate` spent 60.3 Mtok, 25 % of its 240.6 Mtok. A larger
      # cap does not answer it: #901's part is 98 662 B and #902's 149 838 B, so the cap moves the cut
      # rather than removing it. What is read instead is the share the cut already measured, which is why the
      # decision and the item's record are the same string (`metrics.reviewInput`): past half, the round is skipped
      # and the reason is recorded. The gate child decides the item on the diff itself — the round is advisory by its
      # own contract — and the item's first round reads the same diff whether this one ran or not.
      if review_input_cut_halved "$review_input_cut_scale"; then
        pre_gate_skipped=1
        pre_gate_skip_reason="the round before the gate was skipped: its input is halved — $review_input_cut_scale — so it cannot read the diff whole and the gate child decides the item on it"
        progress note "#${issue} $pre_gate_skip_reason"
      fi
      # The arm below keeps the indentation it had before the guard: it is one block, and moving eighty lines whose
      # text did not change is a diff the reader pays for and learns nothing from.
      if [ "$pre_gate_skipped" -eq 0 ]; then
      before=$( { git -C "$worktree" status --porcelain; git -C "$worktree" diff; } |
        { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else cksum | tr -d ' '; fi; } | cut -c1-16)
      pre_gate_report="$item_dir/pre-gate-review.md"
      render_reviewer_prompt "$item_dir/reviewer-pre-gate-prompt.md" "" \
        "$(cat "$LOOP_DIR/prompts/pre-gate-review.md")" "$review_inputs"
      run_child "$item_dir/reviewer-pre-gate-prompt.md" "$pre_gate_report"
      # An answer cut on its way to the file decides nothing, and it is the run's own transport rather than a
      # reviewer that stayed quiet, so the round is asked once more — the rule the rounds after the gate follow
      # (#224). A round a clock ended says so in its own report and is read as it stands.
      pre_gate_deadline=$(report_field "$pre_gate_report" LOOP-DEADLINE 2>/dev/null || true)
      if [ -z "$pre_gate_deadline" ] && [ -z "$(report_field "$pre_gate_report" LOOP-TIMEOUT)" ] &&
        ! answer_complete "$pre_gate_report" '^VERDICT: (PASS|FAIL)'; then
        loop_emit pre-gate-cut-retry last="$(last_line "$pre_gate_report")" --stderr
        pre_gate_replaced_report="$pre_gate_report"
        pre_gate_report="$item_dir/pre-gate-review-retry.md"
        render_reviewer_prompt "$item_dir/reviewer-pre-gate-prompt-retry.md" "" \
          "$(cat "$LOOP_DIR/prompts/pre-gate-review.md")" "$review_inputs"
        run_child "$item_dir/reviewer-pre-gate-prompt-retry.md" "$pre_gate_report"
        pre_gate_deadline=$(report_field "$pre_gate_report" LOOP-DEADLINE 2>/dev/null || true)
      fi
      # ── a bound ended this round: the run restarts it rather than handing the item forward (issue #918) ────────
      #
      # The restart reads the same bounded input in a fresh session and is handed the findings the cut round had
      # written; `LOOP_REVIEW_RESTART_MAX` bounds how many times one round may take it, and a restart begun past the
      # run's deadline is not started at all. The **final** report is the one the guards and the arms below read, so
      # only a second bound is the item's cut — the pre-#918 shape, kept for the round that cannot be answered.
      pre_gate_timeout_line=$(report_field "$pre_gate_report" LOOP-TIMEOUT)
      if [ -n "$pre_gate_timeout_line" ] && [ -z "$pre_gate_deadline" ] &&
        [ "$review_restarts_used" -lt "$review_restart_max" ] && review_restart_before_deadline; then
        review_restarts_used=$((review_restarts_used + 1))
        review_restart_note "the round before the gate" "$pre_gate_timeout_line" "$pre_gate_report"
        render_reviewer_prompt "$item_dir/reviewer-pre-gate-prompt-restart.md" "" \
          "$(cat "$LOOP_DIR/prompts/pre-gate-review.md")" "$review_inputs" \
          "$(review_restart_scope "$pre_gate_report" "$pre_gate_timeout_line" "round before the gate" "")"
        pre_gate_replaced_report="$pre_gate_report"
        pre_gate_report="$item_dir/pre-gate-review-restart.md"
        progress note "#${issue} restarts the round before the gate in a fresh session: the run ended it at $pre_gate_timeout_line, and the findings it had written are handed to the restart"
        run_child "$item_dir/reviewer-pre-gate-prompt-restart.md" "$pre_gate_report"
        pre_gate_deadline=$(report_field "$pre_gate_report" LOOP-DEADLINE 2>/dev/null || true)
      fi
      after=$( { git -C "$worktree" status --porcelain; git -C "$worktree" diff; } |
        { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else cksum | tr -d ' '; fi; } | cut -c1-16)
      # A reviewer that wrote cannot have been the reviewer (D3), and the two guards come first for the reason the
      # post-gate round states: the round is discarded whatever ended the child.
      if [ "$read_only" = on ] && [ "$before" != "$after" ]; then
        pre_gate_refusal_verdict="reviewer-wrote"
        pre_gate_refusal="the pre-gate review round was discarded: the working tree changed while the reviewer ran"
      elif outside_write_decides; then
        pre_gate_refusal_verdict="reviewer-wrote"
        pre_gate_refusal="the pre-gate review round was discarded: the project's own tree changed while the reviewer ran — $outside_write_note${outside_write_attributed:+ (attributed to this round: $outside_write_attributed)}"
      else
        # How long this child ran, for the post-mortem a silent exit leaves (issue #1309): the fact a reader asks for first
    # and the one nothing recorded — `metrics.piExit` says how it ended and not how long it took to end that way.
    child_wall=$(( $(date +%s) - started ))
    if [ -n "$outside_write_note" ]; then
          loop_state step A --name outside-write-pre-gate --status ok --note "$outside_write_note" >/dev/null 2>&1 || true
          progress note "$outside_write_note"
        fi
        pre_gate_timeout_line=$(report_field "$pre_gate_report" LOOP-TIMEOUT)
        if [ -n "$pre_gate_deadline" ]; then
          deadline_claim="$pre_gate_deadline"
          pre_gate_cut=1
          pre_gate_refusal_verdict="deadline"
          pre_gate_refusal="the run's deadline passed while the pre-gate reviewer was running — the round was cut, not refused, so the change is left for the next run"
          # The restart the run paid for was ended at a bound too, so this reading is the second of two and what both
          # wrote is kept for whoever resumes the item (issue #987). The call prints nothing unless the report's own
          # name says it is a restart, so a round the deadline ended once keeps the shape it had. The reading this
          # restart stands in place of is the one the run had in hand before it named the restart — the retry, when
          # the round's first answer was cut on its way to the file — and not the name of its first attempt (#1045).
          review_findings_file=$(review_findings_for_double_cut "$item_dir" "$pre_gate_report" "$pre_gate_replaced_report" || true)
        elif [ -n "$pre_gate_timeout_line" ]; then
          pre_gate_cut=1
          pre_gate_refusal_verdict="cut-short"
          # The ended child's own transcript names the bound and the figure it reached, and the reason on the item
          # quotes that line: a reader of the blocked item must not have to choose between the two bounds, or
          # re-derive from a transcript nobody handed them which number ended the round (issue #829).
          pre_gate_refusal="the run ended the pre-gate reviewer at one of its spend bounds — $pre_gate_timeout_line — the round was cut, not refused, so the change is left for the next run"
          # …and the round's ending is recorded beside the refusals it did not write (issue #923): the item keeps no
          # class for it, so without this the bound that ended the round survives only in the reason's prose.
          # …and, when this is the second bound this round took, what the two readings wrote (issue #987). A
          # restart handed the first reading's findings in its prompt and wrote none of them down, so without this
          # the run's account of the change dies with the sessions that produced it.
          review_findings_file=$(review_findings_for_double_cut "$item_dir" "$pre_gate_report" "$pre_gate_replaced_report" || true)
          round_bound_round="pre-gate"
          round_bound_line=$(bound_key_value "$pre_gate_timeout_line")
          round_bound_key="${round_bound_line%% *}"
          round_bound_value="${round_bound_line##* }"
        elif ! answer_complete "$pre_gate_report" '^VERDICT: (PASS|FAIL)'; then
          # The round's answer never arrived, twice. It refuses nothing — a round that answered nothing is not a
          # reviewer that refused the change (issue #953) — so the round is recorded `unanswered` beside the answers
          # it did not write, and the run carries on to the gate child below: the gate is the item's one verdict.
          pre_gate_unanswered=1
        fi
      fi
      fi
    fi
    if [ -z "$pre_gate_refusal" ] && [ "$head_now" != "$base" ]; then
      # What the round found, in the shape the post-gate round is read in: only an explicit refusal with a count
      # hands anything to the child that follows. A `VERDICT: FAIL` with zero blocking findings is a pass whose
      # notes are recorded, and a report with no count line at all refuses nothing.
      blocking=$(blocking_count "$pre_gate_report")
      pre_gate_findings=""
      pre_gate_verdict=$(report_verdict "$pre_gate_report")
      case "$pre_gate_verdict" in PASS|FAIL|NOTES) ;; *) pre_gate_verdict="" ;; esac
      # A round that answered nothing is the fourth answer the item's record can carry (issue #953): neither a pass
      # nor a refusal, and not the `cut-short` a bound leaves either — no bound ended it, the transport did.
      if [ "$pre_gate_unanswered" -eq 1 ] && [ -z "$pre_gate_verdict" ]; then
        pre_gate_verdict="unanswered"
      fi
      if [ "$pre_gate_verdict" = FAIL ] && [ -n "$blocking" ] && [ "$blocking" -gt 0 ]; then
        pre_gate_findings="$pre_gate_report"
      fi
      # The step the item keeps for this round: the diff read before the gate, or the skip its own input bought
      # (issue #969) — the status the report counts as its own class on the `review:` line.
      if [ "$pre_gate_skipped" -eq 1 ]; then
        loop_state step A --name pre-gate-review --status skip --note "$pre_gate_skip_reason" >/dev/null
      else
        # The note's own words first, and the step second: a value handed to `--note` is data, and the run's lines
        # are the record's (`events.tsv`), so this branch composes no line of its own.
        # What the round read of a cut input (issue #1310): the prompt asks for `LOOP-READ:` only when the input was
        # bounded, and the note carries it beside the verdict, so a round that paged the whole change and one that graded
        # the head alone stop leaving the same record — which is the fact the reviewer's turn bound cannot be sized
        # without.
        pre_gate_read=$(report_field "$pre_gate_report" LOOP-READ 2>/dev/null || true)
        if [ -n "$pre_gate_read" ]; then
          pre_gate_read="; the round read $pre_gate_read"
        fi
        if [ "$pre_gate_verdict" = unanswered ]; then
          pre_gate_note='the round before the gate answered nothing, so it records `unanswered` and the gate child decides the item'
        elif [ -n "$pre_gate_findings" ]; then
          pre_gate_note="$blocking blocking finding(s) handed to the gate child"
        else
          pre_gate_note='no blocking finding'
        fi
        loop_state step A --name pre-gate-review --status ok \
          --note "the diff was read before the gate: $pre_gate_note$pre_gate_read" >/dev/null
      fi
      if [ "$pre_gate_verdict" = unanswered ]; then
        progress note "#${issue} the round before the gate answered nothing twice — the round is recorded unanswered and the gate child decides the item"
      fi
    # The diff was read and nothing refused it, so the corrective round is the next thing the run does.
    pre_gate_ready=1
  fi
fi
}

corrective_round() { # no arguments: the gate child handed the round's blocking findings, and its retry
  gate_prompt_values=(
    "ISSUE=$issue" "CHANGE_ROOT=$worktree" "EVIDENCE_DIR=$item_dir" "BASE=$base"
    "SCRATCH_DIR=$scratch_dir"
    "GATE_CMD=$LOOP_GATE_CMD" "WORKER_SKILLS=$LOOP_WORKER_SKILLS"
    "CHANGE_NAME=${change_diff_ready:--}" "CHANGE_ANSWER=$(report_field "$gate_report" LOOP-CHANGE)"
    "ROOT_CAUSE=$(report_field "$gate_report" LOOP-ROOT-CAUSE)"
    "RED_TEST=$(report_field "$gate_report" LOOP-RED-TEST)"
    "FINDINGS_PATH=${pre_gate_findings:-$(if [ "$pre_gate_verdict" = unanswered ]; then printf 'none — the round before the gate never answered, so nothing was handed forward'; elif [ "$pre_gate_skipped" -eq 1 ]; then printf 'none — the round before the gate was skipped: its input is halved, so this child decides the item on the diff itself'; else printf 'none — the round read before the gate found no blocking finding'; fi)}"
  )
  render_prompt "$LOOP_DIR/prompts/worker-gate.md" "$item_dir/worker-gate-prompt.md" \
    "${gate_prompt_values[@]}"
  # The findings are appended rather than substituted, for the reason the post-gate rework appends them: a
  # report is arbitrary text, and a value substituted into a skeleton is a value the skeleton's own
  # placeholders would then rewrite.
  if [ -n "$pre_gate_findings" ]; then
    printf '\n## The round that read this diff before the gate refused it; apply exactly these findings\n\n' \
      >> "$item_dir/worker-gate-prompt.md"
    cat "$pre_gate_findings" >> "$item_dir/worker-gate-prompt.md"
  fi
  run_child "$item_dir/worker-gate-prompt.md" "$item_dir/worker-gate-report.md"
  gate_exit=$?
  gate_child="gate worker"
  gate_prompt="$item_dir/worker-gate-prompt.md"
  gate_report="$item_dir/worker-gate-report.md"
  # A phase's report is the phase's **answer**, not optional text beside it (issue #810). Measured 2026-11-06 on
  # item #755: the gate child exited 0 and left a 0-byte report, `tail_after_gate` found no gate line and started
  # no tail, the item was decided from that empty file — whose change claim is empty — and the arm that names the
  # item's own tree wrote "reported success but no archived change appears in the run's diff" over a branch that
  # carries a commit. The rule the rounds already follow (#224) is asked of the phase here: an answer that is not
  # an answer is asked once more, the same prompt contract written to a name of its own, and the second silence is
  # this phase's failure — carried to the item's reason by `phase_failure`, never read as the item's tree.
  gate_note="exit $gate_exit"
  if [ "$gate_exit" -eq 0 ] && ! gate_answered "$gate_report"; then
    loop_emit gate-not-answer-retry last="$(last_line "$gate_report")" --stderr
    gate_report="$item_dir/worker-gate-report-retry.md"
    gate_prompt="$item_dir/worker-gate-prompt-retry.md"
    render_prompt "$LOOP_DIR/prompts/worker-gate.md" "$gate_prompt" \
      "${gate_prompt_values[@]}"
    run_child "$gate_prompt" "$gate_report"
    gate_exit=$?
    gate_note="exit $gate_exit"
    if [ "$gate_exit" -eq 0 ] && ! gate_answered "$gate_report"; then
      phase_failure="the gate worker exited 0 and wrote no report, twice — the phase that would have run the gate produced no answer the run could read, so the item is stopped by that phase and not by its own tree"
      gate_note="exit 0 and no report"
    fi
  fi
  gate_write_note="$outside_write_note"
  gate_write_decides=0
  outside_write_decides && gate_write_decides=1
  loop_state step A --name worker-gate \
    --status "$(if [ "$gate_exit" -eq 0 ] && [ -z "$phase_failure" ]; then printf ok; else printf fail; fi)" \
    --note "$gate_note" >/dev/null
}
