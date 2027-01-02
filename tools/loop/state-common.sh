#!/usr/bin/env bash
# state-common.sh — the state file's own plumbing, sourced by the entry and by its four family files (issue #1503).
#
# What lives here is what every verb needs and none of them owns: where the state is for this slot, how the digest is
# taken, and how a write lands. The two readers a report and an item share — `num_or_null` and the repeat rule's own
# counts — are here for the same reason: one file assigns them and five read them, so a second copy would be a second
# answer.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
STATE_FILE=""
STATE_DIR=""
RUNS_DIR=""
LOCK_FILE=""
FLOOR_MINUTES=45
# How many consecutive refusals a run stops on. The pair was the engine's own constant until issue #804: a refusal
# predicts the next item's failure (the same gate, the same provider, the same tree), but two is a prediction made
# from the shortest possible evidence — measured 2026-11-05/06, eight of twelve runs stopped on the pair with 55–90 %
# of their budget unused. The value is recorded (`LOOP_REFUSAL_STREAK_STOP`) rather than fixed here, so a run against
# a flaky provider can be told to try longer, and `2` remains the default for a project that records nothing.
STREAK_STOP=2

# `init` and `lock` resolve the project; every other command needs the state file to already exist, and
# resolves the same way so `LOOP_STATE_FILE` from an explicit environment wins in the self-test.
state_resolve() {
  # Resolved once per script: `loop_resolve` also loads `loop.conf`, and a second call would be a
  # second read of the configuration that produced the first answer.
  [ -n "$LOOP_ROOT" ] && return 0
  # `--slot` is read by the dispatcher before this call and names the run this call is about; `loop_resolve`
  # derives the state file, its events file and the tree from `LOOP_SLOT`, so the flag reaches all three through
  # one key instead of a path this script rebuilds for itself (issue #1402).
  loop_slot_set "$SLOT"
  loop_resolve
  loop_roles_load
  STATE_FILE="$LOOP_STATE_FILE"
  FLOOR_MINUTES=$(loop_conf_value LOOP_ITEM_FLOOR_MINUTES)
  FLOOR_MINUTES="${FLOOR_MINUTES:-45}"
  STREAK_STOP=$(loop_conf_value LOOP_REFUSAL_STREAK_STOP)
  case "$STREAK_STOP" in ''|*[!0-9]*|0) STREAK_STOP=2 ;; esac
  STATE_DIR=$(dirname "$STATE_FILE")
  LOCK_FILE="$STATE_DIR/lock"
  # One lock per slot, not one per repository (issue #1402): a run waiting on its gate is a repository that does
  # nothing only while the wait holds the *slot's* lock, so slot n>1 takes `lock-<n>` and the refusal that
  # survives is the one that matters — a second run in the same slot. Slot 1 keeps `lock`, the name every case,
  # every guideline and every reader already names.
  [ "${LOOP_SLOT:-1}" -eq 1 ] || LOCK_FILE="$LOCK_FILE-$LOOP_SLOT"
  # Where `init` keeps the state it replaces. Empty means `runs/` beside the state file — derived from the
  # state, never a project path, because the engine knows no project (D16). A recorded value is relative to
  # the project root unless it is absolute.
  RUNS_DIR=$(loop_conf_value LOOP_RUNS_DIR)
  case "$RUNS_DIR" in
    "") RUNS_DIR="$STATE_DIR/runs" ;;
    /*) ;;
    *) RUNS_DIR="$LOOP_ROOT/$RUNS_DIR" ;;
  esac
  # A slot's kept runs are its own directory (issue #1402): two runs write `runs/` at the same moment, and a
  # state archived under a start time that is already there is a finished run a reader cannot tell from the other
  # slot's. Slot 1 keeps `runs/`, which is the archive every report of a single run reads.
  [ "${LOOP_SLOT:-1}" -eq 1 ] || RUNS_DIR="$RUNS_DIR-$LOOP_SLOT"
}

need_jq() {
  command -v jq >/dev/null 2>&1 || { echo "state: jq is required" >&2; exit "$LOOP_USAGE"; }
}

now_epoch() { date +%s; }
iso_utc() { date -u -d "@$1" +%Y-%m-%dT%H:%M:%SZ; }

# What the configuration file records, read from the file and never from the shell variable (issue #815): the
# adapter exports `LOOP_TOOL_RESULT_MAX_CHARS` into every child it starts, so a run started from inside one inherits
# the parent's bound, and `loop_conf_value` — which reads the sourced variable — would report it as this run's even
# where the configuration records none. Absent, empty or non-numeric is `0`, the "no bound" every reader of these
# keys already knows. This is the read `tools/pi-child-events.sh` and `tools/gate-attribute.sh` make of the keys they
# apply: read, never sourced.
recorded_bound() { # <key> → the number the run's configuration file records
  local value
  value=$(sed -n 's/^'"$1"'="\{0,1\}\([0-9][0-9]*\)"\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF_PATH" | tail -1)
  case "$value" in ''|*[!0-9]*) value=0 ;; esac
  printf '%s' "$value"
}

digest_of() { # digest of a file's canonical JSON, without the digest field itself
  if command -v sha256sum >/dev/null 2>&1; then
    jq -cS 'del(.stateDigest)' "$1" | sha256sum | cut -c1-16
  else
    jq -cS 'del(.stateDigest)' "$1" | cksum | tr -d ' ' | cut -c1-16
  fi
}

write_state() { # $1 = the state as JSON, without `stateDigest`
  local json digest tmp
  json=$(printf '%s' "$1" | jq -cS 'del(.stateDigest)') || { echo "state: refusing to write malformed state" >&2; exit "$LOOP_USAGE"; }
  tmp=$(mktemp) || { echo "state: cannot create a temporary file" >&2; exit "$LOOP_USAGE"; }
  # The digest is taken from the file that is about to be written, through the same `jq -cS` pipeline
  # the reader uses: a digest computed over a slightly different serialisation would report every
  # untouched state as hand-edited.
  printf '%s' "$json" > "$tmp"
  digest=$(digest_of "$tmp")
  jq -cS --arg digest "$digest" '. + {stateDigest:$digest}' "$tmp" > "$tmp.signed"
  mv "$tmp.signed" "$tmp"
  mkdir -p "$STATE_DIR"
  mv "$tmp" "$STATE_FILE"
}

patch_state() { # $1 = jq program; remaining args are jq arguments (--arg/--argjson pairs first)
  local program="$1"; shift
  local json
  json=$(jq -cS "$program" "$@" "$STATE_FILE") || { echo "state: cannot update $STATE_FILE" >&2; exit "$LOOP_USAGE"; }
  write_state "$json"
}

# The projection: the item state its tracker labels are derived from (issue #1176). `labels.sh` writes it
# before every transition and reads it back in `reconcile`, so the label follows the record and a
# disagreement between the two is repaired rather than read as authority. A map keyed by issue, not a
# list, so a second write for one item replaces the first: the record cannot hold two contradictory
# claims about one item.
require_state() {
  state_resolve
  [ -f "$STATE_FILE" ] || { echo "state: no run state at $STATE_FILE — run 'init' first" >&2; exit "$LOOP_USAGE"; }
  local stored actual
  stored=$(jq -r '.stateDigest // ""' "$STATE_FILE")
  actual=$(digest_of "$STATE_FILE")
  if [ -n "$stored" ] && [ "$stored" != "$actual" ]; then
    loop_note "state: drift — $STATE_FILE no longer matches the digest state.sh wrote ($stored → $actual); a field was edited outside this script"
  fi
}

# ── commands ─────────────────────────────────────────────────────────────────────────────────────

# The state a run leaves behind is the only record of what it attempted, what it spent and why it ended, and
# `init` writes over it. So the file is copied away before it is replaced, named by the start time it carries
# itself: two runs therefore never share an archive, and the name needs nothing but the run's own record
# (issue #207). A run interrupted or crashed never wrote a stop, so its state is still kept — announced on
# stderr, never refused.
keep_replaced_state() {
  [ -f "$STATE_FILE" ] || return 0
  local started path n=1
  started=$(jq -r '.run.startedAt // ""' "$STATE_FILE" 2>/dev/null)
  [ -n "$started" ] || started="undated-$(now_epoch)"
  path="$RUNS_DIR/$started.json"
  while [ -e "$path" ]; do
    path="$RUNS_DIR/$started.$n.json"
    n=$((n + 1))
  done
  mkdir -p "$RUNS_DIR" || loop_die "init: cannot create the runs directory $RUNS_DIR"
  # A state nothing can read is not a record (measured 2027-01-01): `init` copies the run it replaces, and when that
  # file was empty — a run that died before its first write, or an `init` interrupted mid-truncate — the copy is a
  # **0-byte** `runs/undated-<epoch>.json`. 161 of those had accumulated, and every one of them made
  # `labels reconcile` die on `jq -e .` (the caller swallows it with `|| true`), so the labels a replaced run implied
  # were never reconciled — which is where the `carries status/in-flight, but no live run holds it` notices came from.
  #
  # The suffix is the point: `runs/*.json` holds records, so a file that is not one must not wear that name. It is
  # kept, because the bytes are the only trace of the run, but as `.bad` — never matched by a reader that asks for a
  # record, and still there for a person.
  if [ -s "$STATE_FILE" ] && command -v jq >/dev/null 2>&1 && jq -e . "$STATE_FILE" >/dev/null 2>&1; then
    cp "$STATE_FILE" "$path" || loop_die "init: cannot keep the state it replaces at $path"
  else
    path="$RUNS_DIR/$started.bad.json"
    n=1
    while [ -e "$path" ]; do
      path="$RUNS_DIR/$started.bad.$n.json"
      n=$((n + 1))
    done
    cp "$STATE_FILE" "$path" 2>/dev/null || : > "$path"
    loop_note "state: the state being replaced is not a readable record — kept as $path, not as a run"
  fi
  # `jq -e` fails on a missing or empty reason, and on a state no longer parseable at all: either way the run
  # being replaced never said why it ended.
  jq -e '.run.stop.reason // empty' "$STATE_FILE" >/dev/null 2>&1 ||
    loop_note "state: the state being replaced never recorded a stop reason — its run is kept at $path"
}

num_or_null() {
  case "${1:-}" in ''|*[!0-9.]*) printf 'null' ;; *) printf '%s' "$1" ;; esac
}

# What one item's children spent, read from the event stream they appended to (issue #211). The stream is the
# agent's: `tool_execution_end` names the tool that ran, `message_update.usage` carries the latest cumulative
# usage of one response, `turn_end` closes that response, and a compaction carries `tokensBefore`. Four rules
# make the numbers honest:
#
#   * **a turn's spend is its last usage record**, not the sum of its updates — `usage` is cumulative within a
#     response, so summing the updates would count the same tokens once per streamed chunk. The update may be gone
#     and the turn still spend what it spent: a rotation drops the delta lines and keeps the records (issue #840),
#     and every `turn_end` carries the usage its turn ended on as `message.usage` — the same object the last update
#     carried, measured over six archived streams, 746 of 747 turns identical and the 747th carrying no update at all.
#     So the `turn_end` is the record the turn falls back to, never a turn that vanishes from the total;
#   * **the largest context is a maximum, not a sum**: the biggest `input + cacheRead` any turn reported, or a
#     compaction's `tokensBefore` when one happened, because that is the size the window had to hold;
#   * **nothing reported is null, never zero.** A provider that streams no usage leaves zeros, and a zero
#     printed as a figure reads as a measurement nobody made; the report prints `-` for a null;
#   * **a rotated stream is a lower bound, and its record says by how much.** Every figure above is summed from the
#     lines a rotation left behind, so a stream the bound cut spends more than its record says: the
#     `stream_rotation` record the adapter writes first carries the turns and the bytes that rotation took, and they
#     are recorded beside the spend they are missing from (`streamRotation`, issue #841). Measured on the run started
#     2026-11-09T21:42:41Z: nine of fifteen item streams rotated, 1 697 turns dropped against 1 372 recorded.
#
# The shape a session spent its budget in is two more counts (issue #757): the `tool_execution_end` lines are
# the calls and the `turn_end` lines are the turns, and `report.sh` reads their ratio. It is recorded as the two
# counts rather than as the ratio, because a ratio cannot say whether an item was slow or merely empty — and
# because an item's calls and turns are each summed over its children, the way its tokens are. A turn is every
# `turn_end`, not only the ones that reported a usage record: a child that reports no usage still pays a turn,
# and a ratio read over the reporting turns alone would flatter exactly the providers that measure least.
#
# Where and as whom the spend happened are three more figures (issue #759), and they are read from the same lines: a
# run that paid two thirds of its clock inside the gate command and a run that paid it reading printed the same
# shapes in the report, so the number was printed beside nothing it could be judged against (measured over 227 items,
# 2026-11-03: 89.6 h, model 30.1 h, the project's gate 35.1 h, the loop's own self-tests 11.6 h; 1 581 of 2 591 Mtok
# spent after the item's first gate, reviewer 402 Mtok against the worker's 2 168).
#
#   * **`phases`** (`{modelMs, gateMs, otherMs}`) — the model time is the sum of the turns' own `durationMs`, the gate
#     the sum of the `tool_execution_end` durations of the calls whose command runs the gate or one of the checks the
#     profile's map names (issue #857), and every other tool's durations are the third bucket. Which command is the gate
#     is the project's declaration (`LOOP_GATE_CMD`), read as its program's name — never a name this engine carries
#     (`run#engineNamesNoProjectFact`). The three are disjoint: a turn's duration is the model response, the tool's
#     duration the execution that follows it, so they add up to the clock the item's children spent working;
#   * **`gateRepeat`** (`{calls, ms}`) — the part of that gate bucket no `gate.sh` call paid: the check calls a child
#     ran by hand, counted and priced (issue #857). A call that runs a check programme **whole** is not one of them
#     (issue #937): that is the gate's work under another name, so the field counts the calls narrowed to one case.
#     `null` where no child ran one, never the zero a run of none would read as;
#   * **`roles`** — each `session` record opens one child's stream and its first `user` message is the prompt file
#     the run handed it, which is the only thing in the stream that names the role. The path does: `worker-tail` is
#     the tail, `reviewer-pre-gate` the round that reads the diff before the gate, `reviewer` the reviewer, everything
#     else a worker. Read from the prompt's *words* (the rule `tools/loop-spend.py` uses) the tail folds into the
#     worker, because its prompt is `worker-tail-prompt.md`. The round before the gate folded into the reviewer the
#     same way — its prompt carries the word `reviewer` — and that is the one figure of a run that held two reviewers:
#     measured on the run of 2026-11-11T20:36:10Z, item #859 recorded `reviewer: 5576103` of the run's 9 840 445
#     tokens, 56.7 %, with the pre-gate round charged inside it, while `tools/loop-spend.py` already read
#     `reviewer-pre-gate` 12 sessions / 17 557 461 tokens beside `reviewer` 13 / 71 202 907 over the same window
#     (issue #864).
#     A turn can also stand **before** the stream's first `session` record — the record a rotation took off the head,
#     or one a harness writes late — and those turns are tokens the item spent all the same: they are collected in a
#     bucket of their own (`unattributed`), because the `session` record that opens a region is what names the role,
#     and a region no `session` record opened has none — the prompt such a region may still carry is not read as one
#     (issue #832). Read as "no session, so no role" they were counted in `tokens` and in no bucket,
#     and the run of 2026-11-07T19:53:44Z printed 73 220 472 tokens against 55 676 163 under a role with nothing
#     saying where the 24 % went;
#   * **`afterGate`** — over the sessions that ran a gate, the tokens of the turns from the first gate turn on and
#     those sessions' own tokens, so a share has both halves in the record;
#   * **`withheld`** — the repeats the rule replaced, read from the record the rule writes beside this stream
#     (`<its dirname>/tool-result-trims.log`, the path the adapter names): its `LOOP-TOOL-RESULT-REPEAT` lines counted,
#     and the characters they withhold summed as each repeat's own size less the one line that replaced it (issue
#     #831). The stream cannot say it — it holds the tool's answer, not the text the context was handed — so the figure
#     is the rule's own record and nothing else; a file that does not exist yields null — never the zero a record that
#     was read would give — and a state written before the field yields null too, which the report prints as the dash
#     with its reason.
#   * **`repeatReads`** — the second reads the repeat-red rule counted, from the same record: one
#     `LOOP-TOOL-RESULT-REPEAT-READ: <tool> turn=<n> arm=<arm>` line per read of a path **this child** had already been
#     handed (issue #925). It is the rule's own count and not a re-derivation of the stream's: the stream's `dupReads`
#     counts a path one *session* had already read, this one counts a path one *child* was handed, and the rule is the
#     only reader that knows which read it served and which it withheld — which is why the record line carries the arm.
#     A file that does not exist yields null, a record that was read and holds no such line says `0`, and the two must
#     not print the same.
#
# Each is null where nothing was measured, never zero: a stream with no `session` record has no role split, one with
# no `durationMs` no phase figure, and one that ran no gate no position to split at. A stream that holds none of the
# records above — a plain-text command, or another agent's format — yields a null for every figure, so the engine
# reads a child's dialect without depending on it.

# The two figures the repeat-read rules keep for themselves, summed from the record beside the stream: the volume a
# replaced repeat withheld (issue #831) and the second reads the rule counted (issue #925). Both are the rule's own
# record and nothing else — the stream holds the tool's answer, not the text the context was handed — and a file that
# cannot be read prints nothing, which the caller records as null.
#
# One `<tool> chars=<n> kept=<k>` line per repeat it replaced, so a line states the volume the child was not handed —
# `n - k`, floored at zero, because the notice can outgrow a result too small to be worth replacing and the rule then
# withholds nothing.
repeat_withheld() { # repeat_withheld <trims-record> → {"reads":n,"chars":n}
  local file="${1:-}"
  [ -n "$file" ] && [ -r "$file" ] || return 0
  awk '
    /^LOOP-TOOL-RESULT-REPEAT: / {
      chars = 0; kept = 0
      for (i = 1; i <= NF; i++) {
        if ($i ~ /^chars=[0-9]+$/) { split($i, a, "="); chars = a[2] + 0 }
        else if ($i ~ /^kept=[0-9]+$/) { split($i, b, "="); kept = b[2] + 0 }
      }
      n += 1
      if (chars > kept) withheld += chars - kept
    }
    END { printf "{\"reads\":%d,\"chars\":%d}\n", n, withheld }
  ' "$file"
}

# The rule's own count of second reads (issue #925): one line per read of a path this child had already been handed, so the
# count is the number of lines. The match is anchored at the line's own start and on the full prefix, so the
# `LOOP-TOOL-RESULT-REPEAT` lines above — the volume a replaced repeat withheld — are not counted here as reads.
repeat_reads() { # repeat_reads <trims-record> → a count
  local file="${1:-}" n
  [ -n "$file" ] && [ -r "$file" ] || return 0
  n=$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ' "$file" 2>/dev/null) || true
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  printf '%s\n' "$n"
}

