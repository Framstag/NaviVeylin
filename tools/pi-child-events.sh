#!/usr/bin/env bash
# pi-child-events.sh — start one child agent process in its JSON event mode, keep the event stream it writes,
# and print the answer it gave.
#
# Why this file is not part of the loop engine: `tools/loop/**` may name no agent command and no mode flag
# (design D16, `tools/check-portability.sh`, the case `run#engineNamesNoProjectFact`), because the loop is
# meant to be copied into another project with its own agent. The *command* is configuration
# (`LOOP_AGENT_CMD` in `tools/loop/loop.conf`), and the one place a mode flag is a fact about this project's
# agent is this adapter, which that configuration names. The engine therefore stays a caller: it starts
# `LOOP_AGENT_CMD`, reads the answer from stdout and reads the numbers (tool calls, tokens, cost, the largest
# context) from the event file it told the adapter to fill (issue #211).
#
# The mode matters because print mode carries the final assistant text and nothing else: a run could report an
# item's verdict and wall time and not one tool call, token or context size, although the agent's own stream
# carries all three. The stream is kept, so a later reader can re-derive the figures it holds without a second run —
# bounded at `LOOP_CHILD_EVENTS_MAX_BYTES` below, and a rotation is recorded so that what it no longer holds is read as
# the lower bound it is (`:128`–`:139` states the bound and what a rotation keeps).
#
# Usage: pi-child-events.sh <command> [command args…] <prompt-file>
#
#   The **last** argument is the prompt — that is where `run.sh` puts it (`$LOOP_AGENT_CMD "$prompt"`), and
#   every argument before it starts the child, so a project that needs a wrapper keeps it:
#   `LOOP_AGENT_CMD="bash tools/pi-child-events.sh sbx exec pi"`. The flags this adapter adds are appended to that
#   command, immediately before the prompt.
#
# Environment:
#   LOOP_CHILD_EVENTS  the file the event lines are appended to; `run.sh` exports one per item so the item's
#                      children are summed and read as one spend. Unset or empty: the stream is still read and
#                      the answer still printed, and nothing is kept — a child started by hand.
#   LOOP_CHILD_EVENTS_MAX_BYTES  the size past which the kept stream is rotated; unset or empty reads
#                      `LOOP_CHILD_EVENTS_MAX_BYTES` from `tools/loop/loop.conf`, and `0` keeps every line (issue
#                      #802). The value is read here rather than by `run.sh` for the reason the tool-result bound is:
#                      the adapter is the one writer of the stream, and a hand-started child gets the same bound.
#
# Exit: the child's own status, so the run's "the worker process exited N" path keeps its meaning.
set -uo pipefail

# The mode the child is started in, as separate argv words: an option parser reads `--mode` and its value,
# and a single quoted `"--mode json"` is one unknown option to it — measured 2026-10-20, when every child of a
# run died with `Error: Unknown option: --mode json` in under 4 s and the run stopped after 3 min.
mode=(--mode json)

# …and the project's `AGENTS.md` is not handed to the child at all (issue #661). The child is started in the
# project root, so the agent discovers that file there and turns it into the `project_context` section of its
# system prompt — measured at 25 624 of 33 088 characters of system prompt, 77 % of it, on the stream of one
# item (`evidence/sections-probe.py` in the change `2026-10-27-fix-a-child-carries-its-own-route`) — and that
# section is re-read on every turn of a child whose whole work is one item. `--no-context-files` disables that
# discovery and nothing else, which is why it may be the only word added here: the project's tool policy is
# resolved from the directory the process starts in, and `run.sh` still starts every child in the project (spec
# `agent-issue-loop`, "A process runs where the project's own policy applies"; case `run#childStartsInTheProjectRoot`).
# What a phase needs to know about the project is in its own prompt — `prompt#thePhasePromptsCarryTheirOwnRoute`.
context=(--no-context-files)

# …and one bound on what a single tool result may put into the child's context (issue #660). A result is injected
# whole and re-read by every later turn, and nothing in this tree between the tool and the context bounded it: the
# archive these children wrote carried 59.2 M characters of tool output and re-read 876.4 M tokens of it, 53 % of
# everything it spent (`python3 tools/loop-spend.py`). The extension is this tree's, beside this adapter, and every
# child is started through it. The bound is the value `tools/loop/loop.conf` records — **read** here and not sourced,
# the same shape `tools/loop/lib.sh`'s `loop_tmp_dir_for` uses for another tree's configuration — so the recorded
# number has one home; `0`, or a project that records no key, is no bound, and the extension then hands every
# result over unchanged.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
extension=(-e "$here/pi-trim-result.mjs")
# …and the shell does not answer a tree question (issue #687): 9 338 of the archive's 16 987 `ctx_shell` calls (55 %)
# carry a search or read verb — `grep` 4 997, `head` 4 955, `ls` 2 550 — at a p50 of 52 per item, and they chain
# (`grep -> grep` 1 017x in 132 items). The tools that answer them are there and unused (`ctx_grep` 361 calls against
# ~1 700 shell `grep`s), so the policy sits here, where every child is started, and not in a prompt: the second
# extension refuses the call and names `tools/look.sh`, `ctx_grep` or `ctx_read` instead; the arm it leaves to the
# shell is a range read of a file that is no part of the tree — a build log under `/tmp`, an item's own artefact — a
# `sed` that substitutes or writes, and a filter of another command's output. Its own rule is
# `tools/pi-shell-refusal.mjs`, and its
# cases are `tools/loop/tests/loop-cases.sh`'s `policy#*` (the rule) and `adapter#theChildIsStartedWithTheShellPolicy` (this line).
policy=(-e "$here/pi-shell-refusal.mjs")
# …and the directory this project's agent keeps its own tools in is on the child's `PATH` (issue #796). The child
# inherits the run's environment and nothing between the two guarantees it carries that directory: `rg` lives there,
# and 282 of 482 `ctx_grep` calls over this run archive answered `zsh:1: command not found: rg`
# (`evidence/ctx-grep-census.py`), so a run started from a context whose `PATH` lacks it hands every worker no `rg` —
# the binary `ctx_grep` and the agent's own subprocesses look for, while `tools/look.sh` keeps working without it. This
# adapter is the one place a fact about this project's agent may live (design D16, `tools/check-portability.sh`), and
# the directory is a fact about the agent, not about the loop — so it is prepended here, only when it exists, and
# never twice.
for agent_bin in "${PI_CODING_AGENT_DIR:+$PI_CODING_AGENT_DIR/bin}" "${HOME:-}/.pi/agent/bin"; do
  [ -n "$agent_bin" ] && [ -d "$agent_bin" ] || continue
  case ":${PATH:-}:" in
    *":$agent_bin:"*) ;;
    *) export PATH="$agent_bin:${PATH:-/usr/local/bin:/usr/bin:/bin}" ;;
  esac
  break
done
bound=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
  "$here/loop/loop.conf" 2>/dev/null | tail -1)
export LOOP_TOOL_RESULT_MAX_CHARS="${bound:-0}"

# …and which arm the repeat-read rule applies (issue #925). The worker prompt has asked a child to cite a path it has
# already read rather than open it again since #246, and the rule bought nothing: over the run behind that issue 2 167 of
# 2 987 reads (72.5 %) were a second read of a path the item had already read, and `#872` read four paths 283 to 295
# times each across 226 turns. So the second read is a measured number, and the arm decides what it is answered with —
# `refuse`, the value `tools/loop/loop.conf` records since #976, answers it with the earlier result's line range instead
# of the text, and `measure` counts it and still serves the read. Read here, never sourced, as the bound is: the recorded
# value has one home, and a project that records no key or a word this rule does not declare hands the child `measure`.
repeat_arm=$(sed -n 's/^LOOP_REPEAT_READ=["]\{0,1\}\([A-Za-z]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
  "$here/loop/loop.conf" 2>/dev/null | tail -1)
case "$repeat_arm" in refuse) ;; *) repeat_arm=measure ;; esac
export LOOP_REPEAT_READ="$repeat_arm"

# …and how many times one session may ask for the same path before the read is refused whatever arm the run records
# (issue #989). The arm above bounds what a repeat is answered **with** and nothing bounded how often it may be asked:
# #943 read `.pi/issue-loop/items/943/gate.log` 2 372 times over 245 turns and the item was ended at the context bound
# with that one path as the cause, 65 % of the run's duplicate reads. The count is the per-session bound beside the
# character bound, `0` — the value a project that records no key or a value this file does not understand is handed —
# leaves it off, and the extension reads the same grammar `tools/pi-trim-result.mjs` applies.
repeat_refusals=$(sed -n 's/^LOOP_REPEAT_READ_REFUSALS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
  "$here/loop/loop.conf" 2>/dev/null | tail -1)
export LOOP_REPEAT_READ_REFUSALS="${repeat_refusals:-0}"

# …and how long a result the child was handed once stays in its request (issue #1002). The bound above decides what a
# result puts into the context when it arrives and the repeat arm decides what a second read is answered with, so
# neither can take one out again; this key is the third rule's and it is the adapter's, beside the other two, for the
# same reason (D16). A positive whole number of assistant turns is handed over as it is recorded, `0` — the value a
# project that records no key or a value this file does not understand is handed — leaves every request as the session
# holds it, and the extension reads the same grammar `tools/pi-trim-result.mjs` applies.
age_turns=$(sed -n 's/^LOOP_TOOL_RESULT_AGE_TURNS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
  "$here/loop/loop.conf" 2>/dev/null | tail -1)
export LOOP_TOOL_RESULT_AGE_TURNS="${age_turns:-0}"

# …and how many consecutive single-call assistant turns a child may run before its request carries a batch nudge
# (issue #1477). The key is the adapter's beside the age key, for the same reason (D16): a positive whole number of
# turns is handed over as it is recorded, and `0` — the value a project that records no key or a value this file does
# not understand is handed — leaves every request as the session holds it.
nudge_turns=$(sed -n 's/^LOOP_BATCH_NUDGE_TURNS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
  "$here/loop/loop.conf" 2>/dev/null | tail -1)
export LOOP_BATCH_NUDGE_TURNS="${nudge_turns:-0}"

if [ $# -lt 2 ]; then
  printf 'pi-child-events: usage: %s <command> [args…] <prompt-file>\n' "$(basename "$0")" >&2
  exit 2
fi
prompt="${!#}"        # the last argument
cmd=("${@:1:$#-1}")   # …and everything before it starts the child

# The child is handed the prompt's **contents**, not its path (issue #1224). The agent's own CLI is what decides this:
# a bare word is a message, an `@path` is that file's text in the first prompt (`pi [options] [--] [@files...]
# [messages...]`, docs/cli.md). The loop used to pass the bare path, so every child's first act was to read its own
# instructions through the tool-result bound — 16 386 B of worker prompt arriving as 2 000 characters, and on
# 2026-12-10 a tail child that could see neither its rules nor its archive clause and returned 1 020 B having done
# nothing. Measured on #1154: 5 of 5 children read their own prompt first, and its review round spent all 81 turns
# before it graded anything. The file itself stays where it is: it is the run's artefact and the session's name.
prompt_arg="@$prompt"

# Which session a read belongs to is the child this prompt starts (issue #858). A repeat is replaced by one line naming
# the session that read the path, and "this session" is false for every child of an item but its first — so the name is
# the run's own artifact, the prompt the run handed this child, which is the same input `run.sh`'s `child_role` reads. A
# child started by hand still gets a name rather than none.
export LOOP_CHILD_SESSION="$(basename "$prompt" .md)"

# How large the kept stream may grow before its oldest events are dropped (issue #802). Measured 2026-11-06 over
# this archive: 254 `events.jsonl` files held 3 483 MiB — p50 11.84 MiB, p90 29.88 MiB, one 63.47 MiB — and the file
# grows for the item's whole life with no bound anywhere in this path: `LOOP_TOOL_RESULT_MAX_CHARS` bounds a result
# the child sees, not the line that is kept. A bound above the median item's *whole* history leaves an ordinary item
# its stream untouched and caps only the tail that makes the archive gigabytes (census:
# `evidence/archive-census.py`). `0`, or a project that records no key, is no bound.
events_bound=${LOOP_CHILD_EVENTS_MAX_BYTES:-}
if [ -z "$events_bound" ]; then
  events_bound=$(sed -n 's/^LOOP_CHILD_EVENTS_MAX_BYTES=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$here/loop/loop.conf" 2>/dev/null | tail -1)
fi
case "$events_bound" in ''|*[!0-9]*) events_bound=0 ;; esac

events="${LOOP_CHILD_EVENTS:-}"
if [ -n "$events" ]; then
  mkdir -p "$(dirname "$events")" || {
    printf 'pi-child-events: cannot create %s for the event stream\n' "$(dirname "$events")" >&2
    exit 2
  }
  # What a bound cut is a fact of the item, not of the child's memory (issue #660): the record lands beside the
  # child's own event stream, which `run.sh` puts in the item's directory, so a reader of the item can see which
  # result was trimmed and re-read the range instead of trusting a cut line.
  export LOOP_TOOL_RESULT_TRIM_RECORD="$(dirname "$events")/tool-result-trims.log"
  # …and the ledger the repeat rule measures a read against is the **item's**, not the child's (issue #858): the rule
  # keeps it in one `Map` per process, so the child started after this one met every path its item had already read as a
  # first read and was handed the text whole again. The file lives beside the item's stream, as the record does, and
  # every child of the item reads it at its first read and writes back what it read.
  export LOOP_TOOL_RESULT_LEDGER="$(dirname "$events")/tool-result-ledger.tsv"
fi

# The answer is held in a file and not in a variable because the reader below runs in a pipeline, whose
# subshell would discard it: the stream has to be consumed as it is produced (a reader that stops reading
# stalls the child when the pipe buffer fills), and the answer is printed once the child is done.
answer_file=$(mktemp) || { printf 'pi-child-events: cannot create a temporary file\n' >&2; exit 2; }
trap 'rm -f "$answer_file"' EXIT

# Rotate the kept stream rather than let it grow without bound. The **delta** lines go first and every record line
# stays; only a stream that is still over its bound after that pass has its oldest half **summarised** — one record
# per turn, carrying what a reader counts and not the payload it was counted from (issue #971). Either way the
# rotation is *recorded* as the first line, so a reader can tell a rotated stream from a short one; a rotation that
# summarised turns is no lower bound, and the record says so by naming the turns it summarised and the ones it kept.
#
# Why the deltas go first (issue #840): the oldest half of a stream is where the records live, and the records are
# what `state.sh`'s `child_usage_json` sums an item's `turns`, `tokens`, `phases`, `gateRepeat`, `roles` and `afterGate`
# from — so a cut decided by line position made a rotated item's spend a lower bound printed as a measurement. Measured
# on the run started 2026-11-09T21:42:41Z, nine of fifteen item streams rotated and dropped 1 697 `turn_end` records
# against the 1 372 turns the state recorded. What fills a stream is not records but streamed deltas: in
# `items/833/events.jsonl` 16 662 of the ~17 400 surviving lines are `message_update` (4 741 310 of 8 565 562 bytes,
# 55 %), `tool_execution_update` another 255 184 B (3 %), so the deltas alone are most of what a bound has to trim.
#
# `message_update` may only go when **this** stream's `turn_end` records carry the same usage the deltas do: a turn's
# usage is `message_update.usage` (cumulative within a response), every `turn_end` of the measured archive carries it
# as `message.usage` (747 of 747 turns over six item streams), and `state.sh`'s `turns` reads it when no update
# survives — but a provider that reports usage on the updates alone would lose a turn's spend with them. So the pass
# reads the stream once and keeps the updates when any `turn_end` of it carries no `usage` object;
# `tool_execution_update`, which nothing reads, goes either way. A stream that is still over its bound after that is
# a lower bound still — that residue is issue #841, and it stays a *recorded* one.
#
# `dropped_turn_ends` stays in the record for the readers that still add it (`run.sh`'s `child_turns`) and is `0`:
# this pass drops no turn. `dropped_lines` and `dropped_bytes` are what this rotation removed — both passes
# together, and never the record they are written in. Called only when the stream has outgrown its bound, so the
# passes here are paid once per rotation and never per event.
rotate_events() { # rotate_events <file> — drop the delta lines, and the oldest half only if the stream is still over
  # `kept_bytes` is deliberately not local: the caller's own counter is reset to what the rotation left, or a
  # stream that rotated once would rotate on every event after it.
  local f="$1" lines keep drop turns kept rec tmp total delta_types size_before size_tmp lines_tmp
  local turn_ends turn_ends_with_usage drop_updates filter_rc cut size_pass
  lines=$(wc -l < "$f" 2>/dev/null) || true
  case "$lines" in ''|*[!0-9]*) lines=0 ;; esac
  # One line is the line just written: there is nothing older to drop, and dropping it would lose the newest event.
  [ "$lines" -ge 2 ] || return 0

  # The delta pass. Which types may go is a property of the stream being rotated, not of this adapter's assumption
  # about its agent: the updates are dropped only when the stream holds a `turn_end` and **every** one of them carries a
  # usage the turn can be read from instead. A stream with no `turn_end` at all — an update-only stream — keeps them,
  # its updates being the only usage record it has; the opposite reading dropped every usage line a 57-line update-only
  # stream held and `state.sh`'s `turns` read 1 → 0 for it. The match is anchored at the line's own start, so a record
  # line that merely quotes an event line is not taken for a delta and dropped — the one direction a rotation may not
  # err in.
  delta_types='^\{"type": *("message_update"|"tool_execution_update")'
  drop_updates=0
  turn_ends=$(grep -cE '^\{"type": *"turn_end"' "$f" 2>/dev/null) || true
  case "$turn_ends" in ''|*[!0-9]*) turn_ends=0 ;; esac
  turn_ends_with_usage=$(grep -E '^\{"type": *"turn_end"' "$f" 2>/dev/null | grep -cE '"usage": *\{') || true
  case "$turn_ends_with_usage" in ''|*[!0-9]*) turn_ends_with_usage=0 ;; esac
  if [ "$turn_ends" -gt 0 ] && [ "$turn_ends_with_usage" -ge "$turn_ends" ]; then drop_updates=1; fi
  [ "$drop_updates" -eq 1 ] || delta_types='^\{"type": *"tool_execution_update"'
  tmp="$f.rotating.$$"
  size_before=$(wc -c < "$f" 2>/dev/null) || size_before=0
  # The record a previous rotation wrote goes with the pass: the one below replaces it and carries its turn count.
  { grep -vE '^\{"type": *"stream_rotation"' "$f" | grep -vE "$delta_types"; } > "$tmp"
  filter_rc=$?
  case "$size_before" in ''|*[!0-9]*) size_before=0 ;; esac
  if [ "$filter_rc" -gt 1 ]; then rm -f -- "$tmp"; return 0; fi
  lines_tmp=$(wc -l < "$tmp" 2>/dev/null) || lines_tmp=0
  size_tmp=$(wc -c < "$tmp" 2>/dev/null) || size_tmp=0
  case "$lines_tmp" in ''|*[!0-9]*) lines_tmp=0 ;; esac
  case "$size_tmp" in ''|*[!0-9]*) size_tmp=0 ;; esac
  drop=$(( lines - lines_tmp ))
  total=$(( size_before - size_tmp ))

  # The fallback: the records alone outgrew the bound, so the oldest half is summarised (issue #971). Cutting those
  # lines took the `turn_end` records the spend is counted in — the report then printed a lower bound as a
  # measurement — so each turn the prefix holds becomes one record that carries what is read and not the payload it
  # was read from: its index in the stream, the child that ran it, the tool names it called and their count, its
  # usage and its timing. The delta lines are gone already, so the payload here is what a turn's records carry —
  # thinking, message text, a tool result — and the `tool_execution_start` / `tool_execution_end` / `session` /
  # `compaction_end` lines are kept in the shape a reader needs, because `calls`, `tools`, `reads` and the context
  # are counted from them. What survives is no lower bound, and the record names both counts.
  turns=0
  kept=0
  if [ "${events_bound:-0}" -gt 0 ] && [ "$size_tmp" -gt "$events_bound" ] && [ "$lines_tmp" -ge 2 ]; then
    # The pass repeats while the stream is still over its bound: a tail of whole records can outgrow a small bound on
    # its own, and one pass would leave the file past the bound it exists to hold, so the next event would rotate it
    # again — one pass at a time. Each pass halves the lines, so the loop ends, and a pass that frees nothing ends it.
    while [ "$size_tmp" -gt "$events_bound" ] && [ "$lines_tmp" -ge 2 ]; do
      keep=$(( lines_tmp / 2 ))
      cut=$(( lines_tmp - keep ))
      size_pass=$size_tmp
      jq -c -s --argjson cut "$cut" '
        . as $all
        | (reduce range(0; $all | length) as $i ({n: 0, a: 0, out: []};
            $all[$i] as $e
            | (if $e.type == "agent_start" then .a += 1
               elif $e.type == "turn_end" then .n += 1
               else . end)
            | if $i >= $cut then .out += [$e]
              elif $e.type == "agent_start" then .out += [{type: "agent_start"}]
              elif $e.type == "turn_end" then
                (($e.message // {}) as $m
                 | .out += [{type: "turn_end", summarised: true,
                             turn: ($e.turn // .n),
                             agent_start: .a,
                             tools: [($m.content // [])[] | select(.type == "toolCall") | (.name // "")],
                             tool_calls: ([($m.content // [])[] | select(.type == "toolCall")] | length),
                             message: ({role: ($m.role // "assistant")}
                               + (if ($m.usage? // null) == null then {} else {usage: $m.usage} end)
                               + (if ($m.durationMs? // null) == null then {} else {durationMs: $m.durationMs} end)
                               + (if ($m.model? // null) == null then {} else {model: $m.model} end)
                               + (if ($m.responseModel? // null) == null then {} else {responseModel: $m.responseModel} end)
                               + (if ($m.timestamp? // null) == null then {} else {timestamp: $m.timestamp} end)
                               + {content: [($m.content // [])[]
                                            | select(.type == "toolCall")
                                            | {type: "toolCall", id: (.id // ""), name: (.name // "")}
                                              + (if ((.arguments? // {}) | tostring | length) <= 400
                                                 then {arguments: .arguments} else {} end)]})}])
              elif $e.type == "tool_execution_start" then
                .out += [{type: "tool_execution_start", toolCallId: ($e.toolCallId // ""),
                          toolName: ($e.toolName // ""),
                          args: (($e.args? // {}) | {path: (.path? // null), file_path: (.file_path? // null)}
                                | with_entries(select(.value != null)))}]
              elif $e.type == "tool_execution_end" then
                .out += [{type: "tool_execution_end", toolCallId: ($e.toolCallId // ""),
                          toolName: ($e.toolName // ""), durationMs: ($e.durationMs // 0)}]
              elif $e.type == "message_start" and (($e.message.role? // "") == "user") then
                .out += [{type: "message_start", message: {role: "user",
                          content: ((($e.message.content // "")
                            | if type == "array" then ([.[] | (.text? // "")] | join("")) else tostring end)
                            | .[0:200])}}]
              elif $e.type == "session" then .out += [$e]
              elif $e.type == "compaction_end" and (($e.result.tokensBefore? // null) != null) then
                .out += [{type: "compaction_end", result: {tokensBefore: $e.result.tokensBefore}}]
              else . end))
          | .out[]' "$tmp" > "$tmp.cut" 2>/dev/null || break
      mv -- "$tmp.cut" "$tmp"
      lines_tmp=$(wc -l < "$tmp" 2>/dev/null) || lines_tmp=0
      size_tmp=$(wc -c < "$tmp" 2>/dev/null) || size_tmp=0
      case "$lines_tmp" in ''|*[!0-9]*) lines_tmp=0 ;; esac
      case "$size_tmp" in ''|*[!0-9]*) size_tmp=0 ;; esac
      [ "$size_tmp" -lt "$size_pass" ] || break
    done
    # What the record says, read off the stream rather than added up pass by pass: a summary the stream already held
    # is a turn already summarised, so the count of them is the count of turns the run can no longer read in full,
    # and every other `turn_end` is a turn kept.
    turns=$(grep -c '"summarised":true' "$tmp" 2>/dev/null) || true
    case "$turns" in ''|*[!0-9]*) turns=0 ;; esac
    kept=$(grep -c '"type":"turn_end"' "$tmp" 2>/dev/null) || true
    case "$kept" in ''|*[!0-9]*) kept=0 ;; esac
    [ "$kept" -ge "$turns" ] && kept=$(( kept - turns )) || kept=0
    drop=$(( lines - lines_tmp ))
    total=$(( size_before - size_tmp ))
    [ "$total" -ge 0 ] || total=0
  fi

  rec=$(printf '{"type":"stream_rotation","dropped_lines":%s,"dropped_bytes":%s,"dropped_turn_ends":%s,"turns_summarised":%s,"turns_kept":%s,"at":"%s"}' \
    "$drop" "$total" "0" "$turns" "$kept" "$(date -u +%Y-%m-%dT%H:%M:%SZ)")
  { printf '%s\n' "$rec"; cat -- "$tmp"; } > "$tmp.rec" && mv -- "$tmp.rec" "$f"
  rm -f -- "$tmp" "$tmp.cut"
  kept_bytes=$(wc -c < "$f" 2>/dev/null) || kept_bytes=0
  case "$kept_bytes" in ''|*[!0-9]*) kept_bytes=0 ;; esac
}

# The stream is read line by line. A line that is a JSON object is one event and is kept; anything else is the
# command's own text — an agent that ignores the mode flag prints its answer as plain text — and is passed
# through, so such a command still answers the loop and a project needs no second code path to keep working.
#
# The count starts from what the stream already holds, not from zero: the file is one per item and outlives every
# child that appends to it, so a stream that was already past its bound when this child started — an item kept from
# an earlier run, or one written before the bound existed — must be rotated by the first event appended to it, not
# only once *this* child has added a bound's worth of its own. One `wc` per child, paid here and never per event.
kept_bytes=0
if [ -n "$events" ] && [ -f "$events" ]; then
  kept_bytes=$(wc -c < "$events" 2>/dev/null) || kept_bytes=0
  case "$kept_bytes" in ''|*[!0-9]*) kept_bytes=0 ;; esac
fi
"${cmd[@]}" "${extension[@]}" "${policy[@]}" "${mode[@]}" "${context[@]}" "$prompt_arg" | while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    '{'*)
      if [ -n "$events" ]; then
        printf '%s\n' "$line" >> "$events"
        # The bound is kept in a counter rather than re-read from the file: `wc` per event would cost the writer a
        # process per line, and the rotation is triggered a whole half-stream later anyway. The counter counts
        # characters, so a stream of multibyte text can pass the bound by the width of the lines it carries before
        # the rotation trims it to half; it is a bound on growth, and after each rotation the count restarts from the
        # size `wc` reports, not from the estimate.
        if [ "$events_bound" -gt 0 ]; then
          kept_bytes=$(( kept_bytes + ${#line} + 1 ))
          [ "$kept_bytes" -le "$events_bound" ] || rotate_events "$events"
        fi
      fi
      # The authoritative final text is the last completed assistant message (`message_end`, not the
      # delta-only `message_update`), and only that is the answer the loop parses.
      case "$line" in
        *'"message_end"'*)
          text=$(printf '%s' "$line" | jq -r '
            select(.type == "message_end" and .message.role == "assistant")
            | .message.content
            | if type == "string" then .
              elif type == "array" then [.[] | select(.type == "text") | .text] | join("")
              else "" end' 2>/dev/null) || text=""
          if [ -n "$text" ]; then printf '%s' "$text" > "$answer_file"; fi
          ;;
      esac
      ;;
    *) printf '%s\n' "$line" ;;
  esac
done
rc=${PIPESTATUS[0]}

if [ -s "$answer_file" ]; then
  cat "$answer_file"
  printf '\n'
fi
exit "$rc"
