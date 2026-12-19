#!/usr/bin/env bash
# state-readers.sh — what a report needs (issue #1503), sourced by the entry: the event stream folded into one item's
# metrics, and the table that prints them.
#
# The fold is the core's (`tools/loop/core/Spend.java`); what stays here is the shell's reading of the two files beside
# the stream and the shape the report prints. `cmd_report` is the table a caller reads after a run, so its columns are
# appended and never interleaved.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/state-common.sh
source "$here/state-common.sh"
child_usage_json() { # child_usage_json <events-file> → {tools,calls,turns,tokens,cost,context,phases,roles,roleModels,afterGate,gateRepeat,reads,dupReads,dupChars,withheld,repeatReads,streamRotation}
  local events="${1:-}" blob="" gate_prog="" withheld_json repeats_json checks_csv
  # The fold is the core's (issue #1121): it was a 249-line `jq` expression here, the largest single block of the
  # stringly protocol, and it answered turns, tokens, the context worst case, the calls, the phases, the roles and
  # their models, the share after the first gate, the reads a session repeated and what a rotation took — all from one
  # pass, which is one call (`tools/loop/core/Spend.java`, design D2).
  #
  # What stays here is the shell's own reading of the two files beside the stream. The gate is the project's
  # declaration, not a name this engine may carry: `lib.sh`'s `gate_program` reduces `LOOP_GATE_CMD` to the programme a
  # child's tool call names, and `gate_check_programs` names the programmes the gate's own checks start (issue #857).
  #
  # What the repeat rule withheld, from its own record beside the stream (issue #831). The stream records the tool's
  # answer; only the rule knows the size of the one line it handed over instead, so this is the one figure that is not
  # summed from the stream. A record that does not exist leaves it null: a record that was read and holds no repeat
  # line says `0`, which is a measurement, and the two must not print the same.
  if [ -n "$events" ] && [ -f "$events" ]; then
    gate_prog=$(gate_program)
    checks_csv=$(gate_check_programs | sort -u | tr '\n' ',' | sed 's/,$//')
    withheld_json=$(repeat_withheld "$(dirname "$events")/tool-result-trims.log")
    case "$withheld_json" in '{'*) ;; *) withheld_json=null ;; esac
    repeats_json=$(repeat_reads "$(dirname "$events")/tool-result-trims.log")
    case "$repeats_json" in ''|*[!0-9]*) repeats_json=null ;; esac
    blob=$(loop_core spend --events "$events" --gate "$gate_prog" --checks "$checks_csv" \
      --withheld "$withheld_json" --repeats "$repeats_json" 2>/dev/null) || blob=""
  fi
  case "$blob" in
    '{'*) printf '%s' "$blob" ;;
    *) printf '%s' '{"tools":null,"calls":null,"turns":null,"tokens":null,"cost":null,"context":null,"phases":null,"roles":null,"roleModels":null,"afterGate":null,"gateRepeat":null,"reads":null,"dupReads":null,"dupChars":null,"readChars":null,"readFiles":null,"withheld":null,"repeatReads":null,"streamRotation":null}' ;;
  esac
}

# The adoption of a previous attempt's branch is a command the run takes with its own inputs — the project tree
# it lands in, the base it replays onto, the replay itself — and its refusal is not the owner's question (issue
# #794): the branch's own evidence was admissible, so what refused it is a tree a later run finds clean once the
# dirt is gone, and the item is the next run's work. The refusal is recorded beside the pre-screen's exclusion,
# which keeps its verdict, its reason and the branch as evidence; the predicates that read an exclusion as a
# question the owner owes skip an entry that carries the mechanism, so no decision slot is spent and nothing is
# escalated. A mechanism belongs to one record (the rule `done --stop-reason` already keeps), so an item the run
# has worked is refused here rather than recording the same stop twice.
cmd_report() {
  require_state
  # The band an item's spend is read against (issue #662), beside the clocks it belongs with. `0` — or a
  # configuration that records no key, which is what a ported project's is — flags nothing, so the column prints
  # `-` for every row exactly as a row that reported no spend does; report.sh's run-level line says which of the
  # two it is, and nothing here decides an item's outcome from it.
  local tokens_warn
  tokens_warn=$(loop_conf_value LOOP_ITEM_TOKENS_WARN)
  case "$tokens_warn" in ''|*[!0-9]*) tokens_warn=0 ;; esac
  jq -r --argjson over "$tokens_warn" "$(bound_class_jq)"'
    # `of which adopted` joins the line after `cut`, which is the last figure it already had (issue #1065):
    # the closures a run adopted are closures, so `closed` still counts them and the phrase splits them out
    # without moving a figure a case already reads.
    "closed \(.items | map(select(.result == "done")) | length) · mis-diagnosed \(.items | map(select(.result == "falsified")) | length) · skipped \(.items | map(select(.result == "skipped")) | length) · blocked \(.items | map(select(.result == "blocked")) | length) · cut \(.items | map(select(.result == "cut")) | length) · of which adopted \(.items | map(select(.result == "done" and .adopted == true)) | length) of \(.run.items) items · budget \(.run.minutes) min",
    "",
    "| issue | class | verdict | change | root cause | red test | gate | review | wall | tools | tokens | context | outcome | reason | stop | over | calls | dup reads | round | model |",
    "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|",
    (if (.items | length) == 0 then "| — | — | — | — | — | — | — | — | — | — | — | — | nothing processed | — | — | — | — | — | — | — |"
     else (.items[]
       | ((.metrics.wallSeconds // null) as $w
          | if $w == null then "-"
            elif $w < 60 then "\($w | floor)s"
            else "\(($w / 60) | floor)m\(($w % 60) | floor)s" end) as $wall
       | ((.note // "") | gsub("[\\t\\n\\r]+"; " ") | gsub("\\|"; "/")) as $note
       | ((.metrics.rootCause // "") | gsub("[\\t\\n\\r]+"; " ") | gsub("\\|"; "/")) as $cause
       | (if .result == "done" then "-" elif $note != "" then $note elif $cause != "" then $cause else "-" end) as $reason
       | ((.metrics.tools // null) as $tools
          | if $tools == null then "-"
            else ($tools | to_entries | sort_by(.key) | map("\(.key)=\(.value)") | join(" ")) end) as $toolcol
       | ((.metrics.tokens // null) as $t
          | if $t == null then "-"
            else "in=\($t.input) out=\($t.output) cache=\(($t.cacheRead // 0) + ($t.cacheWrite // 0))"
                 + ((.metrics.cost // null) as $c
                    | if $c == null then "" else " cost=$\(($c * 10000 | round) / 10000)" end)
            end) as $tokencol
       | ((.metrics.context // null) as $n | if $n == null then "-" else "\($n)" end) as $contextcol
       # A record written before the field existed has no `stopReason`, one written since carries `null` when no
       # mechanism is given, and only a mechanism block carries a word: all three print `-`, and `//` alone does
       # not, because it yields the empty string for an empty one (#280, review round 1).
       | ((stop_class) as $sc
          | (bound_of) as $bd
          | if $sc == "" then "-"
            elif $sc != "bound" then $sc
            elif (.boundKey // null) != null then "bound \(.boundKey)=\(.boundValue)"
            elif $bd != null then "bound \($bd.boundKey)=\($bd.boundValue)"
            else "bound" end) as $stopcol
       # The round a bound ended is its own column (issue #923): the round is a fact about the item a class cannot
       # carry — which round it was — so it keeps a column of its own beside `stop`. A record written since names the
       # round, its key and its figure; one that predates the field is read from its note. Appended after every column
       # a reader already quoted, for the reason the band and the calls column were appended.
       | ((if (.metrics.roundBound // null) == null then (bound_round) else null end) as $rb
          | if (.metrics.roundBound // null) != null then "\(.metrics.roundBound.round // "-") \(.metrics.roundBound.key)=\(.metrics.roundBound.value)"
            elif $rb != null then "- \($rb.boundKey)=\($rb.boundValue)"
            else "-" end) as $roundcol
       # The band column (issue #662): how far above the recorded bound the spend is, and `-` otherwise — below it,
       # no band recorded, or no spend reported at all, which is the same answer the token cell gives. Appended
       # after the mechanism, so every column the report already had keeps its name and its order.
       | ((.metrics.tokens // null) as $tk
          | (if $tk == null then null
             else (($tk.input // 0) + ($tk.output // 0) + ($tk.cacheRead // 0) + ($tk.cacheWrite // 0)) end) as $tot
          | if $over > 0 and $tot != null and $tot > $over
            then "\(((($tot / $over) * 10) | round) / 10)x" else "-" end) as $overcol
       # The shape the item spent its budget in (issue #757): its tool calls per turn, appended after the band for
       # the reason the band was appended — every column a reader already quoted keeps its index. The two counts are
       # recorded (`tools/loop/state.sh`) and their ratio is derived here; an item that recorded no turn prints
       # `-`, never a zero, exactly as every other unreported figure does. Unlike the band column this one is the
       # figure of the item itself and not a multiple of a bound, so it prints whether or not a floor is recorded —
       # the floor is the comparison the report trend makes, and `0` means no comparison rather than no measurement.
       | ((.metrics.calls // null) as $calls
          | (.metrics.turns // null) as $turns
          | if $calls == null or $turns == null or $turns == 0 then "-"
            else "\(((($calls / $turns) * 100) | round) / 100)" end) as $callscol
        # The reads the item repeated (issue #814), appended for the reason every column since the band was: every
        # index a reader already quotes keeps its number. The cell is `repeat/total` — a count of repeats with no base
        # is a figure nobody can read — and an item whose stream measured no read prints `-`, never a zero.
        | ((.metrics.dupReads // null) as $dup
           | (.metrics.reads // null) as $reads
           | if $dup == null or $reads == null or $reads == 0 then "-" else "\($dup)/\($reads)" end) as $dupcol
       # The outcome column says `adopted` for a closure the run did not work (issue #1065): the closure the run
       # records when it lands a branch an earlier attempt left. A record without the field — every state written
       # before it existed — keeps reading `done`, because `adopted` is the fact and a dash for missing spend is
       # not one.
       # The model the work of the item was spent on (issue #972): `metrics.roleModels.worker` is a `{model: tokens}`
       # object the role tallies are split by, so the cell names the model with the most tokens and `+N` for the
       # further models the role spanned — a run whose worker role crossed three models otherwise reads as one
       # budget. An item whose state records no model prints `-`, the report spelling for a figure it did not
       # measure. Appended after every column a reader already quoted, for the reason the band and the calls column
       # were appended.
       | ((.metrics.roleModels.worker // null) as $rm
          | if $rm == null or ($rm | type) != "object" or ($rm | length) == 0 then "-"
            else ($rm | to_entries | sort_by([-.value, .key])) as $es
              | "\($es[0].key)" + (if ($es | length) > 1 then " +\(($es | length) - 1)" else "" end) end) as $modelcol
       | "| #\(.issue) | \(.class // "-") | \(.verdict) | \(.change // "-") | \(.metrics.rootCause // "-") | \(.metrics.redTest // "-") | \(.metrics.gate // "-") | \(.metrics.reviewRounds // "-") | \($wall) | \($toolcol) | \($tokencol) | \($contextcol) | \(if .result == "done" and .adopted == true then "adopted" else .result end) | \($reason) | \($stopcol) | \($overcol) | \($callscol) | \($dupcol) | \($roundcol) | \($modelcol) |") end),
    "",
    "merged finished attempts: " + (
      [.items[] | select((.merged.branch // "") != "")
        | "#\(.issue) \(.merged.branch) · commits \(.merged.commits) · evidence \(.merged.evidence)"]
      | if length == 0 then "none" else join(" | ") end),
    (if (.excluded | length) == 0 then "no exclusions" else "excluded: \([.excluded[] | "#\(.issue) \(.verdict)\(if (.mechanism // "") == "" then "" else " (\(.mechanism))" end)"] | join(" · "))" end)
  ' "$STATE_FILE"
}

# ── the lock: one run per repository (D12) ───────────────────────────────────────────────────────

# The owner is the caller's own identity, because the lock is taken and released by two different
# `state.sh` processes (the run takes it and its EXIT trap releases it): a lock keyed to this script's
# pid would never be released. The self-test passes an explicit owner for the same reason.
